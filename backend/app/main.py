from fastapi import FastAPI
from fastapi.middleware.gzip import GZipMiddleware

from app.api.v1 import api_router
from app.core.config import get_settings
from app.core.rate_limit import InMemoryRateLimitMiddleware, RateLimitRule


settings = get_settings()

app = FastAPI(
    title=settings.app_name,
    version="0.1.0",
)

app.add_middleware(
    GZipMiddleware,
    minimum_size=settings.response_compression_minimum_size,
)
app.add_middleware(
    InMemoryRateLimitMiddleware,
    default_rule=RateLimitRule(
        requests=settings.public_rate_limit_requests,
        window_seconds=settings.public_rate_limit_window_seconds,
    ),
    scoped_rules={
        f"{settings.api_v1_prefix}/auth": RateLimitRule(
            requests=settings.auth_rate_limit_requests,
            window_seconds=settings.auth_rate_limit_window_seconds,
        ),
    },
    exempt_paths={"/health"},
)


# Accept both GET and HEAD so uptime monitors (UptimeRobot defaults to HEAD)
# get a 200 instead of 405 Method Not Allowed.
@app.api_route("/health", methods=["GET", "HEAD"], tags=["health"])
def healthcheck() -> dict[str, str]:
    return {"status": "ok"}


app.include_router(api_router, prefix=settings.api_v1_prefix)
