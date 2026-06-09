from __future__ import annotations

from collections import deque
from dataclasses import dataclass
from threading import Lock
from time import monotonic

from fastapi import Request
from fastapi.responses import JSONResponse
from starlette.middleware.base import BaseHTTPMiddleware


@dataclass(frozen=True)
class RateLimitRule:
    requests: int
    window_seconds: int


class InMemoryRateLimitMiddleware(BaseHTTPMiddleware):
    def __init__(
        self,
        app,
        *,
        default_rule: RateLimitRule,
        scoped_rules: dict[str, RateLimitRule] | None = None,
        exempt_paths: set[str] | None = None,
    ) -> None:
        super().__init__(app)
        self.default_rule = default_rule
        self.scoped_rules = scoped_rules or {}
        self.exempt_paths = exempt_paths or set()
        self._hits: dict[str, deque[float]] = {}
        self._lock = Lock()

    async def dispatch(self, request: Request, call_next):
        path = request.url.path
        if path in self.exempt_paths:
            return await call_next(request)

        rule = self._resolve_rule(path)
        if rule is not None:
            client_host = request.client.host if request.client else "unknown"
            key = f"{client_host}:{path}"
            allowed, retry_after = self._allow_request(key, rule)
            if not allowed:
                return JSONResponse(
                    status_code=429,
                    content={
                        "detail": "Too many requests. Please slow down and try again shortly.",
                    },
                    headers={"Retry-After": str(retry_after)},
                )

        return await call_next(request)

    def _resolve_rule(self, path: str) -> RateLimitRule | None:
        for prefix, rule in self.scoped_rules.items():
            if path.startswith(prefix):
                return rule
        return self.default_rule

    def _allow_request(self, key: str, rule: RateLimitRule) -> tuple[bool, int]:
        now = monotonic()
        window_start = now - rule.window_seconds

        with self._lock:
            hits = self._hits.setdefault(key, deque())
            while hits and hits[0] <= window_start:
                hits.popleft()

            if len(hits) >= rule.requests:
                retry_after = max(1, int(rule.window_seconds - (now - hits[0])))
                return False, retry_after

            hits.append(now)

        return True, 0
