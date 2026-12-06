import html
import os
import re

import httpx
from dotenv import load_dotenv

from schemas.jobs import Job


load_dotenv()

ADZUNA_URL = "https://api.adzuna.com/v1/api/jobs/{country}/search/{page}"
RESULTS_PER_PAGE = 20


class JobSearchError(Exception):
    """Raised with a message that is safe to show to the user."""


def _clean(text: str | None) -> str:
    # Adzuna highlights matches with HTML tags; strip them and decode entities
    text = re.sub(r"<[^>]+>", "", text or "")
    return " ".join(html.unescape(text).split())


def _to_job(item: dict) -> Job:
    return Job(
        id=str(item.get("id", "")),
        title=_clean(item.get("title")) or "Untitled job",
        company=_clean((item.get("company") or {}).get("display_name")) or None,
        location=_clean((item.get("location") or {}).get("display_name")) or None,
        description=_clean(item.get("description")),
        url=item.get("redirect_url", ""),
        salary_min=item.get("salary_min"),
        salary_max=item.get("salary_max"),
        created=item.get("created"),
        contract_time=item.get("contract_time"),
    )


async def search_jobs(what: str, where: str, page: int) -> tuple[list[Job], int]:
    app_id = os.getenv("ADZUNA_APP_ID")
    app_key = os.getenv("ADZUNA_APP_KEY")
    country = os.getenv("ADZUNA_COUNTRY", "in").lower()

    if not app_id or not app_key:
        raise JobSearchError("Job search isn't set up yet. Please try again later.")

    params = {
        "app_id": app_id,
        "app_key": app_key,
        "results_per_page": RESULTS_PER_PAGE,
        "what": what,
        "content-type": "application/json",
    }

    if where:
        params["where"] = where

    try:
        async with httpx.AsyncClient(timeout=15) as client:
            response = await client.get(
                ADZUNA_URL.format(country=country, page=page),
                params=params
            )
    except httpx.HTTPError as exc:
        raise JobSearchError("Couldn't reach the job search service.") from exc

    if response.status_code != 200:
        raise JobSearchError("Job search is unavailable right now.")

    data = response.json()

    jobs = [
        _to_job(item) for item in data.get("results", [])
        if item.get("redirect_url")
    ]

    return jobs, int(data.get("count", len(jobs)))
