import os
# Limit Tesseract OpenMP threads for low-CPU environments.
os.environ["OMP_THREAD_LIMIT"] = "1"
os.environ["OMP_NUM_THREADS"] = "1"

import time
import logging

from io import BytesIO
from pathlib import Path, PureWindowsPath

import pytesseract

from dotenv import load_dotenv
from langchain_core.documents import Document
from pdf2image import convert_from_bytes
from pypdf import PdfReader
from pypdf.errors import PdfReadError


load_dotenv()

logger = logging.getLogger(__name__)


# Tesseract executable path
tesseract_path = os.getenv("TESSERACT_PATH")

if tesseract_path:
    pytesseract.pytesseract.tesseract_cmd = tesseract_path


# Poppler bin folder path
POPPLER_PATH = os.getenv("POPPLER_PATH") or None


def extract_pdf_pages(data: bytes, source: str) -> list[Document]:

    total_start = time.perf_counter()

    try:
        reader_start = time.perf_counter()

        reader = PdfReader(BytesIO(data))

        if reader.is_encrypted:
            raise ValueError("Upload a PDF without password protection.")

        reader_time = time.perf_counter() - reader_start

        logger.info(
            "PDF READER INITIALIZATION | time=%.2f sec | pages=%s",
            reader_time,
            len(reader.pages)
        )

        documents = []

        for page_number, page in enumerate(reader.pages, 1):

            page_start = time.perf_counter()

            # Step 1: Normal text extraction
            extraction_start = time.perf_counter()

            text = page.extract_text() or ""

            extraction_time = time.perf_counter() - extraction_start

            logger.info(
                "PDF TEXT EXTRACTION | page=%s | time=%.2f sec | "
                "text_found=%s",
                page_number,
                extraction_time,
                bool(text.strip())
            )

            # Step 2: OCR if normal extraction fails
            if not text.strip():

                if not tesseract_path or not Path(tesseract_path).is_file():
                    raise ValueError(
                        "Tesseract not found. Check TESSERACT_PATH in .env."
                    )

                if POPPLER_PATH and not Path(POPPLER_PATH).is_dir():
                    raise ValueError(
                        "Poppler folder not found. Check POPPLER_PATH in .env."
                    )

                images = []

                try:
                    # Convert PDF page into grayscale image
                    render_start = time.perf_counter()

                    images = convert_from_bytes(
                        data,
                        first_page=page_number,
                        last_page=page_number,
                        dpi=150,
                        grayscale=True,
                        poppler_path=POPPLER_PATH
                    )

                    render_time = time.perf_counter() - render_start

                    logger.info(
                        "PDF IMAGE CONVERSION | page=%s | time=%.2f sec",
                        page_number,
                        render_time
                    )

                    if images:

                        # Optimized Tesseract OCR
                        ocr_start = time.perf_counter()

                        text = pytesseract.image_to_string(
                            images[0],
                            lang="eng",
                            config="--oem 1 --psm 6",
                        )

                        ocr_time = time.perf_counter() - ocr_start

                        logger.info(
                            "TESSERACT OCR | page=%s | time=%.2f sec | "
                            "characters=%s",
                            page_number,
                            ocr_time,
                            len(text.strip())
                        )

                except Exception as exc:
                    raise ValueError(
                        f"OCR failed on PDF page {page_number}. "
                        "Check Tesseract and Poppler installation."
                    ) from exc

                finally:
                    # Release image memory after OCR
                    for image in images:
                        image.close()

            # Step 3: Store extracted text
            if text.strip():
                documents.append(
                    Document(
                        page_content=text.strip(),
                        metadata={
                            "source": source,
                            "page": page_number
                        }
                    )
                )

            page_time = time.perf_counter() - page_start

            logger.info(
                "PDF PAGE COMPLETED | page=%s | time=%.2f sec",
                page_number,
                page_time
            )

        total_time = time.perf_counter() - total_start

        logger.info(
            "PDF EXTRACTION TOTAL | pages=%s | documents=%s | time=%.2f sec",
            len(reader.pages),
            len(documents),
            total_time
        )

        return documents

    except PdfReadError as exc:
        raise ValueError("Could not read the PDF.") from exc


def load_document(filename: str, data: bytes) -> list[Document]:

    total_start = time.perf_counter()

    source = PureWindowsPath(filename).name
    suffix = PureWindowsPath(source).suffix.lower()

    if not data or len(data) > 10 * 1024 * 1024:
        raise ValueError("Supply a nonempty document of at most 10 MiB.")

    if suffix == ".pdf":

        documents = extract_pdf_pages(data, source)

    elif suffix == ".txt":

        text = data.decode("utf-8-sig").strip()

        documents = [
            Document(
                page_content=text,
                metadata={"source": source}
            )
        ] if text else []

    else:
        raise ValueError("Supported file types are PDF and TXT.")

    if not documents:
        raise ValueError("No readable text found, even after OCR.")

    logger.info(
        "LOAD DOCUMENT TOTAL | filename=%s | time=%.2f sec",
        source,
        time.perf_counter() - total_start
    )

    return documents
