from __future__ import annotations

from collections.abc import Callable
from random import uniform
from threading import Lock
from time import monotonic


_cache: dict[str, tuple[float, object]] = {}
_locks: dict[str, Lock] = {}
_global_lock = Lock()


def get_cached_value(key: str):
    cached = _cache.get(key)
    if cached is None:
        return None

    expires_at, value = cached
    if monotonic() >= expires_at:
        _cache.pop(key, None)
        return None

    return value


def set_cached_value(
    key: str,
    value,
    *,
    ttl_seconds: float,
    jitter_seconds: float = 0,
):
    ttl = max(ttl_seconds, 0)
    jitter = uniform(0, max(jitter_seconds, 0))
    _cache[key] = (monotonic() + ttl + jitter, value)
    return value


def get_or_set_cached_value(
    key: str,
    loader: Callable[[], object],
    *,
    ttl_seconds: float,
    jitter_seconds: float = 0,
):
    cached = get_cached_value(key)
    if cached is not None:
        return cached

    lock = _get_lock(key)
    with lock:
        cached = get_cached_value(key)
        if cached is not None:
            return cached

        value = loader()
        return set_cached_value(
            key,
            value,
            ttl_seconds=ttl_seconds,
            jitter_seconds=jitter_seconds,
        )


def invalidate_cache_key(key: str) -> None:
    _cache.pop(key, None)


def invalidate_cache_prefix(prefix: str) -> None:
    for key in list(_cache):
        if key.startswith(prefix):
            _cache.pop(key, None)


def clear_cache() -> None:
    _cache.clear()


def _get_lock(key: str) -> Lock:
    with _global_lock:
        existing = _locks.get(key)
        if existing is not None:
            return existing

        created = Lock()
        _locks[key] = created
        return created
