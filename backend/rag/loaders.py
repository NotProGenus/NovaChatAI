import os
# Limit Tesseract OpenMP threads for low-CPU environments.
os.environ["OMP_THREAD_LIMIT"] = "1"
os.environ["OMP_NUM_THREADS"] = "1"

from io import BytesIO
from pathlib import Path, PureWindowsPath

import pdfplumber
import pytesseract

from dotenv import load_dotenv
from langchain_core.documents import Document
from pdf2image import convert_from_bytes
from pdfminer.pdfparser import PDFSyntaxError
from pypdf import PdfReader
from pypdf.errors import PdfReadError


load_dotenv()


# Tesseract executable path
tesseract_path = os.getenv("TESSERACT_PATH")

if tesseract_path:
    pytesseract.pytesseract.tesseract_cmd = tesseract_path


# Poppler bin folder path
POPPLER_PATH = os.getenv("POPPLER_PATH") or None


def _clean_cell(cell) -> str:
    if cell is None:
        return ""
    return " ".join(str(cell).split()).replace("|", "\\|")


def table_to_markdown(rows: list[list]) -> str:
    """Convert extracted table rows into a Markdown table.

    Returns an empty string for things that are not real tables
    (fewer than 2 rows or 2 columns).
    """
    rows = [[_clean_cell(cell) for cell in row] for row in rows]
    rows = [row for row in rows if any(row)]

    if len(rows) < 2:
        return ""

    width = max(len(row) for row in rows)

    if width < 2:
        return ""

    rows = [row + [""] * (width - len(row)) for row in rows]

    lines = [
        "| " + " | ".join(rows[0]) + " |",
        "|" + " --- |" * width,
    ]
    lines += ["| " + " | ".join(row) + " |" for row in rows[1:]]

    return "\n".join(lines)


def ocr_pdf_page(data: bytes, page_number: int) -> str:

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
        images = convert_from_bytes(
            data,
            first_page=page_number,
            last_page=page_number,
            dpi=150,
            grayscale=True,
            poppler_path=POPPLER_PATH
        )

        if not images:
            return ""

        # Optimized Tesseract OCR
        return pytesseract.image_to_string(
            images[0],
            lang="eng",
            config="--oem 1 --psm 6",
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


def extract_pdf_pages(data: bytes, source: str) -> list[Document]:

    try:
        reader = PdfReader(BytesIO(data))

        if reader.is_encrypted:
            raise ValueError("Upload a PDF without password protection.")

        documents = []

        with pdfplumber.open(BytesIO(data)) as pdf:
            for page_number, page in enumerate(pdf.pages, 1):

                # Step 1: Extract tables as Markdown, then the text outside them
                tables = []
                text_area = page

                for table in page.find_tables():
                    markdown = table_to_markdown(table.extract())

                    if markdown:
                        tables.append(markdown)
                        text_area = text_area.outside_bbox(
                            table.bbox, strict=False
                        )

                text = text_area.extract_text() or ""

                # Step 2: OCR if the page has no extractable text
                if not text.strip() and not tables:
                    text = ocr_pdf_page(data, page_number)

                # Step 3: Store page text and each table separately
                metadata = {"source": source, "page": page_number}

                if text.strip():
                    documents.append(
                        Document(
                            page_content=text.strip(),
                            metadata=dict(metadata, kind="text")
                        )
                    )

                for markdown in tables:
                    documents.append(
                        Document(
                            page_content=markdown,
                            metadata=dict(metadata, kind="table")
                        )
                    )

                # Release cached page objects
                page.close()

        return documents

    except (PdfReadError, PDFSyntaxError) as exc:
        raise ValueError("Could not read the PDF.") from exc


def load_document(filename: str, data: bytes) -> list[Document]:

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
                metadata={"source": source, "kind": "text"}
            )
        ] if text else []

    else:
        raise ValueError("Supported file types are PDF and TXT.")

    if not documents:
        raise ValueError("No readable text found, even after OCR.")

    return documents
