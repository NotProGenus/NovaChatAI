import logging
from fastapi import APIRouter, Depends, File, HTTPException, Query, UploadFile
from fastapi.concurrency import run_in_threadpool
from sqlalchemy.orm import Session

from database import get_db
from models.resume import Resume
from models.user import User
from rag.loaders import load_document
from schemas.jobs import (
    JobAskRequest,
    JobAskResponse,
    JobSearchResponse,
    ResumeProfile,
    ResumeResponse,
)
from security.auth import get_current_user
from services.career_ai import ask_about_job, extract_profile, score_jobs
from services.job_search import JobSearchError, search_jobs


logger = logging.getLogger(__name__)

router = APIRouter(prefix="/jobs", tags=["Jobs"])

MAX_RESUME_CHARS = 15000


def _get_resume(db: Session, user_id: int) -> Resume | None:
    return db.query(Resume).filter(Resume.user_id == user_id).first()


def _resume_response(resume: Resume) -> ResumeResponse:
    return ResumeResponse(
        filename=resume.filename,
        profile=ResumeProfile.model_validate_json(resume.profile),
        updated_at=resume.updated_at,
    )


@router.post("/resume", response_model=ResumeResponse)
async def upload_resume(
    file: UploadFile = File(...),
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    try:
        data = await file.read()
        filename = file.filename or "resume.pdf"

        pages = await run_in_threadpool(load_document, filename, data)
        text = "\n\n".join(page.page_content for page in pages)[:MAX_RESUME_CHARS]

        profile = await run_in_threadpool(extract_profile, text)

    except ValueError as exc:
        raise HTTPException(status_code=400, detail=str(exc))

    except Exception:
        logger.exception("RESUME UPLOAD FAILED")
        raise HTTPException(
            status_code=500,
            detail="Couldn't read the resume. Please try again."
        )

    finally:
        await file.close()

    resume = _get_resume(db, current_user.id) or Resume(user_id=current_user.id)
    resume.filename = filename[:255]
    resume.content = text
    resume.profile = profile.model_dump_json()

    db.add(resume)
    db.commit()
    db.refresh(resume)

    return _resume_response(resume)


@router.get("/resume", response_model=ResumeResponse)
def get_resume(
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    resume = _get_resume(db, current_user.id)

    if resume is None:
        raise HTTPException(status_code=404, detail="No resume uploaded yet.")

    return _resume_response(resume)


@router.delete("/resume")
def delete_resume(
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    resume = _get_resume(db, current_user.id)

    if resume is not None:
        db.delete(resume)
        db.commit()

    return {"message": "Resume deleted."}


@router.get("/search", response_model=JobSearchResponse)
async def search(
    what: str = Query(default="", max_length=100),
    where: str = Query(default="", max_length=100),
    page: int = Query(default=1, ge=1, le=20),
    match: bool = True,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    resume = _get_resume(db, current_user.id)
    profile = ResumeProfile.model_validate_json(resume.profile) if resume else None

    # With no keyword, search for the best job title from the resume
    query = what.strip() or (profile.search_query if profile else "")

    if not query:
        raise HTTPException(
            status_code=400,
            detail="Enter a job title, or upload your resume to get matched jobs."
        )

    try:
        jobs, total = await search_jobs(query, where.strip(), page)
    except JobSearchError as exc:
        raise HTTPException(status_code=503, detail=str(exc))

    matched = False

    if match and profile and jobs:
        try:
            matches = await run_in_threadpool(
                score_jobs, profile, resume.content, jobs
            )

            for job in jobs:
                result = matches.get(job.id)

                if result:
                    job.match_score = result.score
                    job.match_reason = result.reason
                    job.matched_skills = result.matched_skills[:5]
                    job.missing_skills = result.missing_skills[:5]

            jobs.sort(key=lambda job: job.match_score or 0, reverse=True)
            matched = True

        except Exception:
            # Still show the jobs, just without scores
            logger.exception("JOB MATCHING FAILED")

    return JobSearchResponse(
        jobs=jobs,
        total=total,
        page=page,
        query=query,
        location=where.strip() or None,
        matched=matched,
    )


@router.post("/ask", response_model=JobAskResponse)
async def ask(
    data: JobAskRequest,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    resume = _get_resume(db, current_user.id)

    try:
        answer = await run_in_threadpool(
            ask_about_job,
            data.question,
            data.job,
            resume.content if resume else None,
            [message.model_dump() for message in data.history],
        )
    except Exception:
        logger.exception("JOB QUESTION FAILED")
        raise HTTPException(
            status_code=500,
            detail="Couldn't answer that right now. Please try again."
        )

    return JobAskResponse(answer=answer)
