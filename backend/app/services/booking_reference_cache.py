from __future__ import annotations

from app.core.simple_cache import (
    clear_cache,
    get_cached_value as get_cached_reference,
    get_or_set_cached_value,
    set_cached_value,
)


_TTL_SECONDS = 600.0
_JITTER_SECONDS = 30.0


def get_cached_value(key: str):
    return get_cached_reference(key)


def set_cached_value(
    key: str,
    value,
    *,
    ttl_seconds: float = _TTL_SECONDS,
) -> object:
    return set_cached_value(
        key,
        value,
        ttl_seconds=ttl_seconds,
        jitter_seconds=_JITTER_SECONDS,
    )


def get_or_set_reference(
    key: str,
    loader,
    *,
    ttl_seconds: float = _TTL_SECONDS,
):
    return get_or_set_cached_value(
        key,
        loader,
        ttl_seconds=ttl_seconds,
        jitter_seconds=_JITTER_SECONDS,
    )


def invalidate_booking_reference_cache() -> None:
    clear_cache()
