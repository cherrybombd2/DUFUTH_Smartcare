from __future__ import annotations

from uuid import uuid4

from fastapi import HTTPException, status

from app.core.simple_cache import invalidate_cache_key, invalidate_cache_prefix
from app.repositories.faq_repo import FaqRepository
from app.repositories.hospital_info_repo import HospitalInfoRepository
from app.schemas.admin_content import (
    AdminFaqCreateRequest,
    AdminFaqUpdateRequest,
    AdminHospitalInfoUpsertRequest,
)


class AdminContentService:
    def __init__(
        self,
        *,
        hospital_info_repo: HospitalInfoRepository,
        faq_repo: FaqRepository,
    ) -> None:
        self.hospital_info_repo = hospital_info_repo
        self.faq_repo = faq_repo

    def get_hospital_info(self) -> dict:
        info = self.hospital_info_repo.get()
        if info:
            return info
        return {
            "id": self.hospital_info_repo.document_id,
            "hospitalName": "",
            "tagline": None,
            "address": None,
            "phone": None,
            "email": None,
            "emergencyPhone": None,
            "workingHours": None,
            "visitingHours": None,
            "website": None,
            "directions": None,
            "about": None,
            "notice": None,
        }

    def upsert_hospital_info(self, payload: AdminHospitalInfoUpsertRequest) -> dict:
        result = self.hospital_info_repo.upsert(
            {
                "hospitalName": payload.hospital_name.strip(),
                "tagline": self._nullable(payload.tagline),
                "address": self._nullable(payload.address),
                "phone": self._nullable(payload.phone),
                "email": self._nullable(payload.email),
                "emergencyPhone": self._nullable(payload.emergency_phone),
                "workingHours": self._nullable(payload.working_hours),
                "visitingHours": self._nullable(payload.visiting_hours),
                "website": self._nullable(payload.website),
                "directions": self._nullable(payload.directions),
                "about": self._nullable(payload.about),
                "notice": self._nullable(payload.notice),
            }
        )
        invalidate_cache_key("content:hospital-info")
        return result

    def list_faq_items(self, *, limit: int = 200, offset: int = 0) -> list[dict]:
        return self.faq_repo.list_all(limit=limit, offset=offset)

    def create_faq_item(self, payload: AdminFaqCreateRequest) -> dict:
        result = self.faq_repo.create(
            faq_id=f"faq_{uuid4().hex[:12]}",
            data={
                "question": payload.question.strip(),
                "answer": payload.answer.strip(),
                "category": self._nullable(payload.category),
                "sortOrder": payload.sort_order,
                "isActive": payload.is_active,
            },
        )
        invalidate_cache_prefix("content:faq:")
        return result

    def update_faq_item(self, faq_id: str, payload: AdminFaqUpdateRequest) -> dict:
        existing = self.faq_repo.get_by_id(faq_id)
        if not existing:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="FAQ item not found.",
            )

        updates: dict[str, object] = {}
        if payload.question is not None:
            updates["question"] = payload.question.strip()
        if payload.answer is not None:
            updates["answer"] = payload.answer.strip()
        if payload.category is not None:
            updates["category"] = self._nullable(payload.category)
        if payload.sort_order is not None:
            updates["sortOrder"] = payload.sort_order
        if payload.is_active is not None:
            updates["isActive"] = payload.is_active

        result = self.faq_repo.update(faq_id, updates)
        invalidate_cache_prefix("content:faq:")
        return result

    def _nullable(self, value: str | None) -> str | None:
        if value is None:
            return None
        trimmed = value.strip()
        return trimmed or None
