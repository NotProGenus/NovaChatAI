import logging

import httpx
import re

from fastapi import APIRouter, Depends, File, Form, HTTPException, Response, UploadFile
from fastapi.concurrency import run_in_threadpool

from rag.loaders import load_document
from schemas.career import (
    CareerAnalysis,
    InterviewQuestions,
    InterviewQuestionsRequest,
    JobSearchRequest,
    JobSearchResponse,
    ResumeExportRequest,
)
from security.auth import get_current_user
from services.career import (
    analyze_resume,
    build_search_links,
    generate_interview_questions,
    search_jobs,
)
from services.resume_export import markdown_to_docx, markdown_to_pdf

logger = logging.getLogger(__name__)

router = APIRouter(
    prefix="/career",
    tags=["Career Hub"]
)


def _extract_resume_text(filename: str, data: bytes) -> str:
    documents = load_document(filename=filename, data=data)
    return "\n\n".join(doc.page_content for doc in documents)


@router.post("/analyze", response_model=CareerAnalysis)
async def analyze(
    file: UploadFile = File(...),
    job_title: str = Form(..., min_length=2, max_length=120),
    location: str | None = Form(default=None, max_length=80),
    current_user=Depends(get_current_user)
):
    """ATS score, improvement tips, interview questions and a rewritten resume."""
    filename = file.filename or ""

    if not filename.lower().endswith(".pdf"):
        raise HTTPException(status_code=400, detail="Upload your resume as a PDF.")

    try:
        data = await file.read()

        resume_text = await run_in_threadpool(_extract_resume_text, filename, data)

        return await run_in_threadpool(
            analyze_resume,
            resume_text,
            job_title.strip(),
            (location or "").strip() or None
        )

    except ValueError as exc:
        logger.warning("Career analyze validation failed: %s", exc)
        raise HTTPException(status_code=400, detail=str(exc))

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
    """A new batch of interview questions that skips the ones already shown."""
    try:
        questions = await run_in_threadpool(
            generate_interview_questions,
            data.job_title.strip(),
            data.resume,
            data.exclude,
            data.count,
        )
    except Exception:
        logger.exception("INTERVIEW QUESTIONS FAILED")
        raise HTTPException(
            status_code=500,
            detail="Could not create new questions. Please try again."
        )

    return {"questions": questions}


EXPORT_TYPES = {
    "pdf": "application/pdf",
    "docx": "application/vnd.openxmlformats-officedocument.wordprocessingml.document",
}


@router.post(
    "/resume/export",
    response_class=Response,
    responses={200: {"content": {mime: {} for mime in EXPORT_TYPES.values()}}},
)
async def export_resume(
    data: ResumeExportRequest,
    current_user=Depends(get_current_user)
):
    """The improved resume as a PDF or Word file."""
    convert = markdown_to_pdf if data.format == "pdf" else markdown_to_docx

    try:
        content = await run_in_threadpool(convert, data.markdown, data.title)
    except Exception:
        logger.exception("RESUME EXPORT FAILED")
        raise HTTPException(status_code=500, detail="Could not create the file.")

    name = re.sub(r"[^A-Za-z0-9]+", "_", data.title).strip("_") or "resume"

    return Response(
        content=content,
        media_type=EXPORT_TYPES[data.format],
        headers={
            "Content-Disposition": f'attachment; filename="{name}.{data.format}"'
        },
    )


@router.post("/jobs", response_model=JobSearchResponse)
async def jobs(
    data: JobSearchRequest,
    current_user=Depends(get_current_user)
):
    """Live job openings, plus search links for LinkedIn, Naukri and Indeed."""
    query = data.query.strip()
    location = (data.location or "").strip() or None

    links = build_search_links(query, location)

    try:
        result = await search_jobs(query, location, data.cursor)

    except (RuntimeError, httpx.HTTPError, ValueError):
        logger.exception("JOB SEARCH FAILED")
        # Still useful: the user can open the job boards directly
        result = None

    listings, next_cursor = result or ([], None)

    return {
        "jobs": listings,
        "search_links": links,
        "live_results": result is not None,
        "next_cursor": next_cursor,
    }
