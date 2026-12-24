"""Turn the Markdown resume from Gemini into a PDF or a Word document.

Only the Markdown the resume prompt asks for is handled:
'# ' name, '## ' sections, '### ' sub-headings, '- ' bullets,
**bold**, *italic* and [links](url). Anything else is printed as plain text.
"""

import os
import re
from dataclasses import dataclass
from io import BytesIO
from pathlib import Path

from docx import Document
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.shared import Inches, Pt, RGBColor
from fpdf import FPDF

ACCENT = (37, 99, 235)
TEXT = (33, 33, 33)
MUTED = (90, 90, 90)

# Unicode fonts tried in order: env override, Docker (fonts-dejavu-core), Windows
FONT_CANDIDATES = [
    (
        os.getenv("RESUME_FONT_REGULAR", ""),
        os.getenv("RESUME_FONT_BOLD", ""),
        os.getenv("RESUME_FONT_ITALIC", ""),
    ),
    (
        "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf",
        "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
        "/usr/share/fonts/truetype/dejavu/DejaVuSans-Oblique.ttf",
    ),
    (
        "C:/Windows/Fonts/arial.ttf",
        "C:/Windows/Fonts/arialbd.ttf",
        "C:/Windows/Fonts/ariali.ttf",
    ),
]

# Used only when no Unicode font is found and the PDF falls back to Helvetica
LATIN1_REPLACEMENTS = {
    "\u2013": "-", "\u2014": "-", "\u2022": "-", "\u2018": "'", "\u2019": "'",
    "\u201c": '"', "\u201d": '"', "\u2026": "...", "\u20b9": "Rs.", "\u00a0": " ",
}


@dataclass
class Line:
    kind: str  # h1, h2, h3, bullet, text, blank
    text: str


def _parse(markdown: str) -> list[Line]:
    # Hyphen and space variants that many fonts have no glyph for
    for char in ("‐", "‑", "‒"):
        markdown = markdown.replace(char, "-")
    markdown = markdown.replace("​", "").replace(" ", " ")

    lines = []
    for raw in markdown.replace("\r\n", "\n").split("\n"):
        stripped = raw.strip()

        if not stripped:
            lines.append(Line("blank", ""))
        elif re.fullmatch(r"[-*_]{3,}", stripped):
            continue  # horizontal rules: section headings already draw one
        elif stripped.startswith("### "):
            lines.append(Line("h3", stripped[4:].strip()))
        elif stripped.startswith("## "):
            lines.append(Line("h2", stripped[3:].strip()))
        elif stripped.startswith("# "):
            lines.append(Line("h1", stripped[2:].strip()))
        elif re.match(r"^[-*+•]\s+", stripped):
            lines.append(Line("bullet", re.sub(r"^[-*+•]\s+", "", stripped)))
        else:
            lines.append(Line("text", stripped))
    return lines


def _runs(text: str) -> list[tuple[str, bool, bool]]:
    """Split inline Markdown into (text, bold, italic) pieces."""
    text = re.sub(r"\[([^\]]+)\]\(([^)]+)\)", r"\1", text)  # [label](url) -> label
    text = text.replace("`", "")

    runs = []
    pattern = re.compile(r"(\*\*[^*]+\*\*|__[^_]+__|\*[^*\s][^*]*\*)")
    for part in pattern.split(text):
        if not part:
            continue
        if (part.startswith("**") and part.endswith("**")) or (
            part.startswith("__") and part.endswith("__")
        ):
            runs.append((part[2:-2], True, False))
        elif part.startswith("*") and part.endswith("*") and len(part) > 2:
            runs.append((part[1:-1], False, True))
        else:
            runs.append((part, False, False))
    return runs


def _plain(text: str) -> str:
    return "".join(piece for piece, _, _ in _runs(text))


# ---------- PDF ----------

class _ResumePDF(FPDF):

    def __init__(self):
        super().__init__(format="A4")
        self.set_margins(18, 16, 18)
        self.set_auto_page_break(auto=True, margin=16)
        self.unicode = self._load_unicode_font()
        self.body_font = "Body" if self.unicode else "Helvetica"

    def _load_unicode_font(self) -> bool:
        for regular, bold, italic in FONT_CANDIDATES:
            if not regular or not Path(regular).is_file():
                continue
            bold = bold if bold and Path(bold).is_file() else regular
            italic = italic if italic and Path(italic).is_file() else regular
            self.add_font("Body", "", regular)
            self.add_font("Body", "B", bold)
            self.add_font("Body", "I", italic)
            return True
        return False

    def clean(self, text: str) -> str:
        if self.unicode:
            return text
        for char, replacement in LATIN1_REPLACEMENTS.items():
            text = text.replace(char, replacement)
        return text.encode("latin-1", "replace").decode("latin-1")

    def write_runs(self, text: str, size: float, height: float):
        for piece, bold, italic in _runs(text):
            style = ("B" if bold else "") + ("I" if italic else "")
            self.set_font(self.body_font, style, size)
            self.write(height, self.clean(piece))
        self.ln(height)


def markdown_to_pdf(markdown: str, title: str = "Resume") -> bytes:
    pdf = _ResumePDF()
    pdf.set_title(title)
    pdf.add_page()
    width = pdf.w - pdf.l_margin - pdf.r_margin

    for line in _parse(markdown):
        pdf.set_text_color(*TEXT)

        if line.kind == "blank":
            pdf.ln(1.5)

        elif line.kind == "h1":
            pdf.set_font(pdf.body_font, "B", 20)
            pdf.multi_cell(width, 9, pdf.clean(_plain(line.text)), align="C")
            pdf.ln(1)

        elif line.kind == "h2":
            pdf.ln(3)
            pdf.set_text_color(*ACCENT)
            pdf.set_font(pdf.body_font, "B", 12.5)
            pdf.multi_cell(width, 6.5, pdf.clean(_plain(line.text).upper()))
            pdf.set_draw_color(*ACCENT)
            pdf.set_line_width(0.4)
            y = pdf.get_y() + 0.5
            pdf.line(pdf.l_margin, y, pdf.l_margin + width, y)
            pdf.ln(2.5)

        elif line.kind == "h3":
            pdf.ln(1)
            pdf.set_font(pdf.body_font, "B", 11)
            pdf.multi_cell(width, 5.5, pdf.clean(_plain(line.text)))

        elif line.kind == "bullet":
            indent = 5
            pdf.set_font(pdf.body_font, "", 10.5)
            pdf.set_x(pdf.l_margin + 1)
            pdf.cell(indent - 1, 5.2, pdf.clean("•"))
            # Wrap the bullet text under itself, not under the bullet
            old_margin = pdf.l_margin
            pdf.set_left_margin(old_margin + indent)
            pdf.write_runs(line.text, 10.5, 5.2)
            pdf.set_left_margin(old_margin)
            pdf.ln(0.6)

        else:
            pdf.set_text_color(*TEXT)
            pdf.write_runs(line.text, 10.5, 5.2)
            pdf.ln(0.6)

    return bytes(pdf.output())


# ---------- Word ----------

def _add_runs(paragraph, text: str, size: float = 10.5):
    for piece, bold, italic in _runs(text):
        run = paragraph.add_run(piece)
        run.bold = bold
        run.italic = italic
        run.font.size = Pt(size)


def markdown_to_docx(markdown: str, title: str = "Resume") -> bytes:
    document = Document()
    document.core_properties.title = title

    for section in document.sections:
        section.top_margin = section.bottom_margin = Inches(0.6)
        section.left_margin = section.right_margin = Inches(0.7)

    normal = document.styles["Normal"]
    normal.font.name = "Calibri"
    normal.font.size = Pt(10.5)
    normal.paragraph_format.space_after = Pt(2)

    accent = RGBColor(*ACCENT)

    for line in _parse(markdown):
        if line.kind == "blank":
            continue

        if line.kind == "h1":
            paragraph = document.add_paragraph()
            paragraph.alignment = WD_ALIGN_PARAGRAPH.CENTER
            run = paragraph.add_run(_plain(line.text))
            run.bold = True
            run.font.size = Pt(20)

        elif line.kind == "h2":
            heading = document.add_heading(_plain(line.text).upper(), level=2)
            heading.paragraph_format.space_before = Pt(10)
            heading.paragraph_format.space_after = Pt(3)
            for run in heading.runs:
                run.font.color.rgb = accent
                run.font.size = Pt(12.5)

        elif line.kind == "h3":
            paragraph = document.add_paragraph()
            paragraph.paragraph_format.space_before = Pt(4)
            run = paragraph.add_run(_plain(line.text))
            run.bold = True
            run.font.size = Pt(11)

        elif line.kind == "bullet":
            _add_runs(document.add_paragraph(style="List Bullet"), line.text)

        else:
            _add_runs(document.add_paragraph(), line.text)

    buffer = BytesIO()
    document.save(buffer)
    return buffer.getvalue()
