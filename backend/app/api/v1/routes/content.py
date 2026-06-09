from __future__ import annotations

from fastapi import APIRouter, Depends, Response

from app.core.config import get_settings
from app.core.dependencies import get_content_service
from app.core.http_cache import set_cache_headers
from app.core.pagination import PaginationParams, get_pagination_params
from app.schemas.content import FaqItemResponse, HospitalInfoResponse
from app.services.content_service import ContentService


router = APIRouter()
settings = get_settings()


@router.get("/hospital-info", response_model=HospitalInfoResponse)
def get_hospital_info(
    response: Response,
    content_service: ContentService = Depends(get_content_service),
) -> HospitalInfoResponse:
    set_cache_headers(
        response,
        max_age_seconds=settings.content_cache_max_age_seconds,
    )
    return HospitalInfoResponse.model_validate(content_service.get_hospital_info())


@router.get("/faq", response_model=list[FaqItemResponse])
def list_faq_items(
    response: Response,
    pagination: PaginationParams = Depends(get_pagination_params),
    content_service: ContentService = Depends(get_content_service),
) -> list[FaqItemResponse]:
    set_cache_headers(
        response,
        max_age_seconds=settings.content_cache_max_age_seconds,
    )
    return [
        FaqItemResponse.model_validate(item)
        for item in content_service.list_faq_items(
            limit=pagination.limit,
            offset=pagination.offset,
        )
    ]
