from datetime import datetime
from typing import Literal

from pydantic import BaseModel, Field


class ResumeProfile(BaseModel):
    """What the AI reads from a resume."""

    headline         : str = Field(
        default="",
        description="One-line summary, e.g. 'Backend developer with 2 years of Python'."
    )
    skills           : list[str] = Field(
        default_factory=list,
        description="Technical and professional skills, most important first. At most 25."
    )
    job_titles       : list[str] = Field(
        default_factory=list,
        description="Job titles that fit this person, best fit first. At most 5."
    )
    experience_years : float | None = Field(
        default=None,
        description="Total years of work experience, or null if unclear."
    )
    location         : str | None = Field(
        default=None,
        description="City or region the person is based in, or null if not stated."
    )
    search_query     : str = Field(
        default="",
        description="The single best job title to search for, 1 to 3 words, e.g. 'python developer'."
    )


class ResumeResponse(BaseModel):

    filename   : str
    profile    : ResumeProfile
    updated_at : datetime | None = None


class Job(BaseModel):

    id             : str
    title          : str
    company        : str | None = None
    location       : str | None = None
    description    : str = ""
    url            : str
    salary_min     : float | None = None
    salary_max     : float | None = None
    created        : str | None = None
    contract_time  : str | None = None

    # Filled in when the job is matched against the user's resume
    match_score    : int | None = None
    match_reason   : str | None = None
    matched_skills : list[str] = Field(default_factory=list)
    missing_skills : list[str] = Field(default_factory=list)


class JobSearchResponse(BaseModel):

    jobs     : list[Job]
    total    : int
    page     : int
    query    : str
    location : str | None = None
    matched  : bool


class JobChatMessage(BaseModel):

    role    : Literal["user", "assistant"]
    content : str


class JobAskRequest(BaseModel):

    job      : Job
    question : str = Field(..., min_length=1, max_length=2000)
    history  : list[JobChatMessage] = Field(default_factory=list, max_length=20)


class JobAskResponse(BaseModel):

    answer : str
