import logging

import httpx

from fastapi import APIRouter, Depends, File, Form, HTTPException, Response, UploadFile
from fastapi.concurrency import run_in_threadpool
from security.auth import get_current_user

from schemas.career import (
    CareerAnalysis,
    InterviewQuestions,
    InterviewQuestionsRequest,
    JobSearchRequest,
    JobSearchResponse,
    ResumeExportRequest
)

from services.career import (
    analyze_resume,
    generate_interview_questions,
    read_resume
)

from services.jobs import build_search_links, search_jobs
from services.resume_export import EXPORT_TYPES, export_resume

logger = logging.getLogger(__name__)

router = APIRouter(
    prefix="/career",
    tags=["Career Hub"]
)


@router.post("/analyze", response_model=CareerAnalysis)
async def analyze(
    file: UploadFile = File(...),
    job_title: str = Form(..., min_length=2, max_length=120),
    location: str | None = Form(default=None, max_length=80),
    current_user=Depends(get_current_user)
):
    try:
        data = await file.read()

        resume_text = await run_in_threadpool(
            read_resume,
            file.filename or "",
            data
        )

        result = await run_in_threadpool(
            analyze_resume,
            resume_text,
            job_title.strip(),
            (location or "").strip() or None
        )

        return result

    except ValueError as exc:
        logger.warning(
            "Career analyze validation failed: %s",
            str(exc)
        )
        raise HTTPException(
            status_code=400,
            detail=str(exc)
        )

    except Exception:
        logger.exception("CAREER ANALYZE FAILED")
        raise HTTPException(
            status_code=500,
            detail="Could not analyze the resume. Please try again."
        )

    finally:
        await file.close()


@router.post("/interview-questions", response_model=InterviewQuestions)
async def interview_questions(
    data: InterviewQuestionsRequest,
    current_user=Depends(get_current_user)
):
    try:
        questions = await run_in_threadpool(
            generate_interview_questions,
            data.job_title.strip(),
            data.resume,
            data.exclude,
            data.count
        )

        return {"questions": questions}

    except Exception:
        logger.exception("INTERVIEW QUESTIONS FAILED")
        raise HTTPException(
            status_code=500,
            detail="Could not create new questions. Please try again."
        )


@router.post(
    "/resume/export",
    response_class=Response,
    responses={200: {"content": {mime: {} for mime in EXPORT_TYPES.values()}}}
)
async def resume_export(
    data: ResumeExportRequest,
    current_user=Depends(get_current_user)
):
    try:
        content, media_type, filename = await run_in_threadpool(
            export_resume,
            data.markdown,
            data.title,
            data.format
        )

    except Exception:
        logger.exception("RESUME EXPORT FAILED")
        raise HTTPException(
            status_code=500,
            detail="Could not create the file."
        )

    return Response(
        content=content,
        media_type=media_type,
        headers={
            "Content-Disposition": f'attachment; filename="{filename}"'
        }
    )


@router.post("/jobs", response_model=JobSearchResponse)
async def jobs(
    data: JobSearchRequest,
    current_user=Depends(get_current_user)
):
    query = data.query.strip()
    location = (data.location or "").strip() or None

    links = build_search_links(query, location)

    try:
        result = await search_jobs(query, location, data.cursor)

    except (RuntimeError, httpx.HTTPError, ValueError):
        logger.exception("JOB SEARCH FAILED")
        result = None

    listings, next_cursor = result or ([], None)

    return {
        "jobs": listings,
        "search_links": links,
        "live_results": result is not None,
        "next_cursor": next_cursor
    }
