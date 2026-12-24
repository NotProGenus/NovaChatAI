from typing import Literal

from pydantic import BaseModel, Field


class CareerAnalysis(BaseModel):
    """What Gemini returns for one resume. Also the /career/analyze response."""

    ats_score: int = Field(
        ..., ge=0, le=100,
        description="How well the resume would pass an ATS for the target role, 0-100."
    )
    ats_summary: str = Field(
        ..., description="One or two sentences explaining the score."
    )
    strengths: list[str] = Field(
        default_factory=list,
        description="Up to 4 things the resume already does well for this role."
    )
    tips: list[str] = Field(
        default_factory=list,
        description="3 to 6 short, specific fixes that would raise the ATS score."
    )
    missing_keywords: list[str] = Field(
        default_factory=list,
        description="Up to 10 keywords recruiters expect for this role that are absent."
    )
    interview_questions: list[str] = Field(
        default_factory=list,
        description="6 to 8 interview questions likely for this role and this resume."
    )
    improved_resume: str = Field(
        ..., description="The full resume rewritten for the target role, in Markdown."
    )
    job_search_query: str = Field(
        ..., description="A short job-board search query, e.g. 'Flutter Developer'."
    )


class ResumeExportRequest(BaseModel):

    markdown: str = Field(..., min_length=20, max_length=60000)
    format: Literal["pdf", "docx"] = "pdf"
    title: str = Field(default="Resume", max_length=120)


class JobSearchRequest(BaseModel):

    query: str = Field(..., min_length=2, max_length=120)
    location: str | None = Field(default=None, max_length=80)
    cursor: str | None = Field(
        default=None, max_length=4000,
        description="next_cursor from the previous response, to load more jobs."
    )


class JobListing(BaseModel):

    id: str
    title: str
    company: str | None = None
    company_logo: str | None = None
    location: str | None = None
    employment_type: str | None = None
    salary: str | None = None
    is_remote: bool = False
    posted_at: str | None = None
    publisher: str | None = None
    apply_link: str
    description: str | None = None


class JobSearchLink(BaseModel):

    site: str
    url: str


class JobSearchResponse(BaseModel):

    jobs: list[JobListing]
    search_links: list[JobSearchLink]
    live_results: bool = Field(
        ..., description="False when no job API key is set and only search links are returned."
    )
    next_cursor: str | None = None
