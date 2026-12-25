import base64
import json
import os
from urllib.parse import quote, quote_plus

import httpx
from dotenv import load_dotenv

from schemas.career import JobListing, JobSearchLink

load_dotenv()

JSEARCH_URL = "https://jsearch.p.rapidapi.com/search-v2"
JSEARCH_HOST = "jsearch.p.rapidapi.com"


def build_search_links(query: str, location: str | None) -> list[JobSearchLink]:
    """Search pages on the big job boards. These need no API key."""
    loc = (location or "").strip()

    naukri_slug = quote(query.strip().lower().replace(" ", "-")) + "-jobs"
    if loc:
        naukri_slug += "-in-" + quote(loc.lower().replace(" ", "-"))

    return [
        JobSearchLink(
            site="LinkedIn",
            url=(
                "https://www.linkedin.com/jobs/search/?keywords="
                f"{quote_plus(query)}&location={quote_plus(loc or 'India')}"
            ),
        ),
        JobSearchLink(
            site="Naukri",
            url=f"https://www.naukri.com/{naukri_slug}",
        ),
        JobSearchLink(
            site="Indeed",
            url=(
                f"https://in.indeed.com/jobs?q={quote_plus(query)}"
                f"&l={quote_plus(loc)}"
            ),
        ),
    ]


def _job_location(job: dict) -> str | None:
    if job.get("job_location"):
        return job["job_location"]

    parts = [job.get("job_city"), job.get("job_state"), job.get("job_country")]
    joined = ", ".join(p for p in parts if p)
    return joined or None


def _to_listing(job: dict) -> JobListing | None:
    link = job.get("job_apply_link") or job.get("job_google_link")

    if not job.get("job_title") or not link:
        return None

    description = (job.get("job_description") or "").strip()
    salary = job.get("job_salary_string")

    return JobListing(
        id=str(job.get("job_id") or link),
        title=job["job_title"],
        company=job.get("employer_name"),
        company_logo=job.get("employer_logo"),
        location=_job_location(job),
        employment_type=job.get("job_employment_type"),
        salary=salary if isinstance(salary, str) and salary.strip() else None,
        is_remote=bool(job.get("job_is_remote")),
        posted_at=job.get("job_posted_at_datetime_utc"),
        publisher=job.get("job_publisher"),
        apply_link=link,
        description=description[:400] or None,
    )


def _raw_jobs(body: dict) -> list:
    """search-v2 nests jobs under data.jobs; the old API used a bare list."""
    data = body.get("data") or {}
    if isinstance(data, list):
        return data
    return data.get("jobs") or []


def _search_stages(query: str, location: str | None) -> list[tuple[str, str]]:
    """Narrow searches can have only a few postings, so widen step by step."""
    recent = os.getenv("JSEARCH_DATE_POSTED", "month")

    if not location:
        return [(query, recent), (query, "all")]

    return [
        (f"{query} in {location}", recent),
        (f"{query} in {location}", "all"),
        (query, recent),
    ]


def _encode_cursor(stage: int, page_cursor: str | None) -> str:
    raw = json.dumps({"s": stage, "c": page_cursor}, separators=(",", ":"))
    return base64.urlsafe_b64encode(raw.encode()).decode()


def _decode_cursor(cursor: str | None) -> tuple[int, str | None]:
    if not cursor:
        return 0, None
    try:
        data = json.loads(base64.urlsafe_b64decode(cursor.encode()))
        return int(data.get("s", 0)), data.get("c") or None
    except (ValueError, TypeError, AttributeError):
        # A raw JSearch cursor from an older app version
        return 0, cursor


async def search_jobs(
    query: str,
    location: str | None = None,
    cursor: str | None = None
) -> tuple[list[JobListing], str | None] | None:
    """Returns (jobs, next_cursor), or None when JSEARCH_API_KEY is not set.

    The cursor encodes the search stage and that stage's JSearch cursor.
    """
    api_key = os.getenv("JSEARCH_API_KEY")

    if not api_key:
        return None

    stages = _search_stages(query, location)
    stage, page_cursor = _decode_cursor(cursor)

    headers = {
        "X-RapidAPI-Key": api_key,
        "X-RapidAPI-Host": JSEARCH_HOST,
    }

    async with httpx.AsyncClient(timeout=30) as client:
        while stage < len(stages):
            stage_query, date_posted = stages[stage]
            params = {
                "query": stage_query,
                "country": os.getenv("JSEARCH_COUNTRY", "in"),
                "language": "en",
                "date_posted": date_posted,
                "num_pages": 1,
            }
            if page_cursor:
                params["cursor"] = page_cursor

            response = await client.get(
                JSEARCH_URL, params=params, headers=headers
            )

            if response.status_code in (401, 403):
                raise RuntimeError("The job search API key was rejected.")

            if response.status_code == 429:
                raise RuntimeError("The job search API quota is used up.")

            response.raise_for_status()

            body = response.json()
            data = body.get("data")
            next_page = data.get("cursor") if isinstance(data, dict) else None

            listings = [
                listing
                for listing in (
                    _to_listing(job) for job in _raw_jobs(body)
                    if isinstance(job, dict)
                )
                if listing
            ]

            if next_page:
                next_cursor = _encode_cursor(stage, next_page)
            elif stage + 1 < len(stages):
                next_cursor = _encode_cursor(stage + 1, None)
            else:
                next_cursor = None

            if listings or next_cursor is None:
                return listings, next_cursor

            stage, page_cursor = _decode_cursor(next_cursor)

    return [], None
