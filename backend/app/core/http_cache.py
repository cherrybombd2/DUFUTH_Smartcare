from __future__ import annotations

from fastapi import Response


def set_cache_headers(
    response: Response,
    *,
    max_age_seconds: int,
    is_public: bool = True,
) -> None:
    scope = "public" if is_public else "private"
    response.headers["Cache-Control"] = f"{scope}, max-age={max_age_seconds}"
