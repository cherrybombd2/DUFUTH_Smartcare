from __future__ import annotations

from dataclasses import dataclass

from fastapi import Query


@dataclass(frozen=True)
class PaginationParams:
    limit: int
    offset: int


def get_pagination_params(
    limit: int = Query(default=200, ge=1, le=500),
    offset: int = Query(default=0, ge=0, le=5000),
) -> PaginationParams:
    return PaginationParams(limit=limit, offset=offset)


def paginate_list[T](items: list[T], *, limit: int, offset: int) -> list[T]:
    if offset >= len(items):
        return []
    return items[offset : offset + limit]
