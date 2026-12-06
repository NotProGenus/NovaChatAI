import logging
from fastapi import APIRouter, Depends, UploadFile, File, HTTPException
from security.auth import get_current_user
from rag.pipeline import RAGPipeline
from schemas.rag_schema import (
    RAGQuery,
    RAGQueryResponse,
    RAGUploadResponse
)

logger = logging.getLogger(__name__)

router = APIRouter(
    prefix="/rag",
    tags=["RAG"]
)


@router.post("/upload", response_model=RAGUploadResponse)
async def upload_document(
    file: UploadFile = File(...),
    current_user=Depends(get_current_user)
):
    try:
        logger.info(
            "RAG upload started | user_id=%s | filename=%s",
            current_user.id,
            file.filename
        )

        data = await file.read()

        logger.info(
            "RAG file received | filename=%s | size=%s bytes",
            file.filename,
            len(data)
        )

        pipeline = RAGPipeline(user_id=current_user.id)

        logger.info("RAG pipeline initialized")

        result = pipeline.ingest(
            filename=file.filename,
            data=data
        )

        logger.info(
            "RAG upload successful | document_id=%s | chunks=%s",
            result.get("document_id"),
            result.get("chunks")
        )

        return {
            "message": "Document uploaded and indexed successfully.",
            "filename": file.filename,
            **result
        }

    except ValueError as exc:
        logger.warning(
            "RAG upload validation failed: %s",
            str(exc)
        )
        raise HTTPException(
            status_code=400,
            detail=str(exc)
        )

    except Exception:
        logger.exception("RAG DOCUMENT UPLOAD FAILED")
        raise HTTPException(
            status_code=500,
            detail="Document processing failed."
        )

    finally:
        await file.close()


@router.post("/query", response_model=RAGQueryResponse)
async def query_document(
    data: RAGQuery,
    current_user=Depends(get_current_user)
):
    try:
        logger.info(
            "RAG query started | user_id=%s | document_id=%s",
            current_user.id,
            data.document_id
        )

        pipeline = RAGPipeline(user_id=current_user.id)

        result = pipeline.ask(
            question=data.question,
            document_id=data.document_id,
            k=data.k
        )

        logger.info("RAG query completed successfully")

        return result

    except ValueError as exc:
        logger.warning(
            "RAG query validation failed: %s",
            str(exc)
        )
        raise HTTPException(
            status_code=400,
            detail=str(exc)
        )

    except Exception:
        logger.exception("RAG QUERY FAILED")
        raise HTTPException(
            status_code=500,
            detail="Failed to generate an answer."
        )

