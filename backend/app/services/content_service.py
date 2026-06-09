from __future__ import annotations

from fastapi import HTTPException, status

from app.core.config import get_settings
from app.core.simple_cache import get_or_set_cached_value, invalidate_cache_key
from app.repositories.faq_repo import FaqRepository
from app.repositories.hospital_info_repo import HospitalInfoRepository


class ContentService:
    def __init__(
        self,
        *,
        hospital_info_repo: HospitalInfoRepository,
        faq_repo: FaqRepository,
    ) -> None:
        self.hospital_info_repo = hospital_info_repo
        self.faq_repo = faq_repo
        self.settings = get_settings()

    def get_hospital_info(self) -> dict:
        hospital_info = get_or_set_cached_value(
            "content:hospital-info",
            self.hospital_info_repo.get,
            ttl_seconds=self.settings.content_cache_max_age_seconds,
            jitter_seconds=max(5, self.settings.content_cache_max_age_seconds * 0.1),
        )
        if not hospital_info:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Hospital information has not been configured yet.",
            )
        return hospital_info

    def list_faq_items(self, *, limit: int = 200, offset: int = 0) -> list[dict]:
        cache_key = f"content:faq:{limit}:{offset}"
        return get_or_set_cached_value(
            cache_key,
            lambda: self.faq_repo.list_active(limit=limit, offset=offset),
            ttl_seconds=self.settings.content_cache_max_age_seconds,
            jitter_seconds=max(5, self.settings.content_cache_max_age_seconds * 0.1),
        )

    def invalidate_cached_content(self) -> None:
        invalidate_cache_key("content:hospital-info")
