import io
import re
import tempfile
from pathlib import Path
import pypandoc
from markdown_it import MarkdownIt
from markdown_pdf import MarkdownPdf, Section

PDF_CSS = """
body { font-family: sans-serif; font-size: 10.5pt; color: #212121; line-height: 1.4; }
h1   { text-align: center; font-size: 20pt; margin: 0 0 4pt 0; }
h2   { color: #2563eb; font-size: 12.5pt; border-bottom: 1px solid #2563eb;
       margin: 12pt 0 4pt 0; }
h3   { font-size: 11pt; margin: 6pt 0 2pt 0; }
p    { margin: 0 0 4pt 0; }
ul   { margin: 0 0 4pt 0; padding-left: 14pt; }
li   { margin: 0 0 2pt 0; }
a    { color: #2563eb; text-decoration: none; }
"""

EXPORT_TYPES = {
    "pdf": "application/pdf",
    "docx": "application/vnd.openxmlformats-officedocument.wordprocessingml.document",
}


def markdown_to_pdf(markdown: str, title: str = "Resume") -> bytes:
    pdf = MarkdownPdf(toc_level=0)
    # The resume text comes from the model: render Markdown only, no raw HTML
    pdf.m_d = MarkdownIt("commonmark", {"html": False}).enable("table")
    pdf.meta = {**MarkdownPdf.meta, "title": title}

    pdf.add_section(Section(markdown, toc=False), user_css=PDF_CSS)

    buffer = io.BytesIO()
    pdf.save_bytes(buffer)
    return buffer.getvalue()


def markdown_to_docx(markdown: str, title: str = "Resume") -> bytes:
    # Pandoc writes .docx only to a file, not to stdout
    with tempfile.TemporaryDirectory() as folder:
        output = Path(folder) / "resume.docx"
        pypandoc.convert_text(
            markdown,
            to="docx",
            format="gfm",
            outputfile=str(output),
            extra_args=["--metadata", f"pagetitle={title}"],
        )
        return output.read_bytes()


def export_resume(markdown: str, title: str, file_format: str) -> tuple[bytes, str, str]:
    """Returns (file bytes, media type, download filename)."""
    convert = markdown_to_pdf if file_format == "pdf" else markdown_to_docx

    content = convert(markdown, title)

    name = re.sub(r"[^A-Za-z0-9]+", "_", title).strip("_") or "resume"

    return content, EXPORT_TYPES[file_format], f"{name}.{file_format}"
