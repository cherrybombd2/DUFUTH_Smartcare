from __future__ import annotations

import re

from fastapi import HTTPException, status

from app.repositories.appointment_repo import AppointmentRepository
from app.repositories.availability_slot_repo import AvailabilitySlotRepository
from app.repositories.department_repo import DepartmentRepository
from app.repositories.doctor_repo import DoctorRepository
from app.schemas.admin_department import (
    AdminDepartmentCreateRequest,
    AdminDepartmentUpdateRequest,
)
from app.services.booking_reference_cache import invalidate_booking_reference_cache


class AdminDepartmentService:
    def __init__(
        self,
        department_repo: DepartmentRepository,
        doctor_repo: DoctorRepository,
        slot_repo: AvailabilitySlotRepository,
        appointment_repo: AppointmentRepository,
    ) -> None:
        self.department_repo = department_repo
        self.doctor_repo = doctor_repo
        self.slot_repo = slot_repo
        self.appointment_repo = appointment_repo

    def list_departments(self, *, limit: int = 200, offset: int = 0) -> list[dict]:
        return self.department_repo.list_all(limit=limit, offset=offset)

    def create_department(self, payload: AdminDepartmentCreateRequest) -> dict:
        department_id = self._slugify(payload.name)
        existing = self.department_repo.get_by_id(department_id)
        if existing:
            raise HTTPException(
                status_code=status.HTTP_409_CONFLICT,
                detail="A department with that name already exists.",
            )

        department = self.department_repo.create(
            department_id,
            {
                "name": payload.name.strip(),
                "description": payload.description,
                "icon": payload.icon,
                "isActive": payload.is_active,
            },
        )
        invalidate_booking_reference_cache()
        return department

    def update_department(
        self,
        department_id: str,
        payload: AdminDepartmentUpdateRequest,
    ) -> dict:
        existing = self.department_repo.get_by_id(department_id)
        if not existing:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Department not found.",
            )

        updates: dict[str, object] = {}
        if payload.name is not None:
            updates["name"] = payload.name.strip()
        if payload.description is not None:
            updates["description"] = payload.description
        if payload.icon is not None:
            updates["icon"] = payload.icon
        if payload.is_active is not None:
            updates["isActive"] = payload.is_active

        if not updates:
            return existing

        department = self.department_repo.update(department_id, updates)
        invalidate_booking_reference_cache()
        return department

    def delete_department(self, department_id: str) -> None:
        existing = self.department_repo.get_by_id(department_id)
        if not existing:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Department not found.",
            )

        if self.doctor_repo.has_any_for_department(department_id):
            raise HTTPException(
                status_code=status.HTTP_409_CONFLICT,
                detail=(
                    "This department cannot be deleted because doctors are still linked "
                    "to it. Reassign or remove them first."
                ),
            )

        if self.slot_repo.has_any_for_department(department_id):
            raise HTTPException(
                status_code=status.HTTP_409_CONFLICT,
                detail=(
                    "This department cannot be deleted because availability slots are "
                    "still linked to it. Remove those slots first."
                ),
            )

        if self.appointment_repo.has_any_for_department(department_id):
            raise HTTPException(
                status_code=status.HTTP_409_CONFLICT,
                detail=(
                    "This department cannot be deleted because appointment records "
                    "already exist for it. Deactivate it instead to preserve history."
                ),
            )

        self.department_repo.delete(department_id)
        invalidate_booking_reference_cache()

    def _slugify(self, value: str) -> str:
        slug = re.sub(r"[^a-z0-9]+", "-", value.strip().lower()).strip("-")
        if not slug:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="Department name must contain letters or numbers.",
            )
        return slug
