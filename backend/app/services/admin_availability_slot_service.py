from __future__ import annotations

import re

from fastapi import HTTPException, status

from app.repositories.availability_slot_repo import AvailabilitySlotRepository
from app.repositories.department_repo import DepartmentRepository
from app.repositories.doctor_repo import DoctorRepository
from app.schemas.admin_availability_slot import (
    AdminAvailabilitySlotBulkCreateRequest,
    AdminAvailabilitySlotCreateRequest,
    AdminAvailabilitySlotUpdateRequest,
)


class AdminAvailabilitySlotService:
    def __init__(
        self,
        *,
        slot_repo: AvailabilitySlotRepository,
        department_repo: DepartmentRepository,
        doctor_repo: DoctorRepository,
    ) -> None:
        self.slot_repo = slot_repo
        self.department_repo = department_repo
        self.doctor_repo = doctor_repo

    def list_slots(
        self,
        *,
        department_id: str | None = None,
        doctor_id: str | None = None,
        slot_date: str | None = None,
        limit: int = 200,
        offset: int = 0,
    ) -> list[dict]:
        return self.slot_repo.list_all(
            department_id=department_id,
            doctor_id=doctor_id,
            slot_date=slot_date,
            limit=limit,
            offset=offset,
        )

    def create_slot(self, payload: AdminAvailabilitySlotCreateRequest) -> dict:
        self._validate_department_and_doctor(
            department_id=payload.department_id,
            doctor_id=payload.doctor_id,
        )

        slot_id = self._build_slot_id(
            doctor_id=payload.doctor_id,
            slot_date=payload.date,
            start_time=payload.start_time,
        )
        if self.slot_repo.get_by_id(slot_id):
            raise HTTPException(
                status_code=status.HTTP_409_CONFLICT,
                detail="A slot already exists for that doctor, date, and start time.",
            )

        return self.slot_repo.create(
            slot_id,
            {
                "departmentId": payload.department_id,
                "doctorId": payload.doctor_id,
                "date": payload.date,
                "startTime": payload.start_time,
                "endTime": payload.end_time,
                "status": payload.status,
                "bookedBy": None,
                "appointmentId": None,
            },
        )

    def bulk_create_slots(
        self,
        payload: AdminAvailabilitySlotBulkCreateRequest,
    ) -> list[dict]:
        self._validate_department_and_doctor(
            department_id=payload.department_id,
            doctor_id=payload.doctor_id,
        )

        created: list[dict] = []
        existing_slots = self.slot_repo.list_all(
            doctor_id=payload.doctor_id,
            slot_date=payload.date,
        )
        existing_ids = {str(item.get("id", "")) for item in existing_slots}
        seen_ids: set[str] = set()

        for slot in payload.slots:
            slot_id = self._build_slot_id(
                doctor_id=payload.doctor_id,
                slot_date=payload.date,
                start_time=slot.start_time,
            )
            if slot_id in seen_ids or slot_id in existing_ids:
                raise HTTPException(
                    status_code=status.HTTP_409_CONFLICT,
                    detail="One or more bulk slots already exist for that doctor and time.",
                )
            seen_ids.add(slot_id)

        for slot in payload.slots:
            slot_id = self._build_slot_id(
                doctor_id=payload.doctor_id,
                slot_date=payload.date,
                start_time=slot.start_time,
            )
            created.append(
                self.slot_repo.create(
                    slot_id,
                    {
                        "departmentId": payload.department_id,
                        "doctorId": payload.doctor_id,
                        "date": payload.date,
                        "startTime": slot.start_time,
                        "endTime": slot.end_time,
                        "status": payload.status,
                        "bookedBy": None,
                        "appointmentId": None,
                    },
                )
            )

        return created

    def update_slot(
        self,
        slot_id: str,
        payload: AdminAvailabilitySlotUpdateRequest,
    ) -> dict:
        existing = self.slot_repo.get_by_id(slot_id)
        if not existing:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Availability slot not found.",
            )

        if existing.get("status") == "booked":
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="Booked slots cannot be edited or deactivated from admin tools.",
            )

        department_id = payload.department_id or existing.get("departmentId")
        doctor_id = payload.doctor_id or existing.get("doctorId")
        self._validate_department_and_doctor(
            department_id=department_id,
            doctor_id=doctor_id,
        )

        next_date = payload.date or existing.get("date")
        next_start_time = payload.start_time or existing.get("startTime")
        next_end_time = payload.end_time or existing.get("endTime")
        next_status = payload.status or existing.get("status")

        duplicates = self.slot_repo.list_all(
            doctor_id=doctor_id,
            slot_date=next_date,
        )
        for duplicate in duplicates:
            if duplicate.get("id") == slot_id:
                continue
            if duplicate.get("startTime") == next_start_time:
                raise HTTPException(
                    status_code=status.HTTP_409_CONFLICT,
                    detail="A slot already exists for that doctor, date, and start time.",
                )

        updates = {
            "departmentId": department_id,
            "doctorId": doctor_id,
            "date": next_date,
            "startTime": next_start_time,
            "endTime": next_end_time,
            "status": next_status,
            "bookedBy": None,
            "appointmentId": None,
        }

        return self.slot_repo.update(slot_id, updates)

    def _validate_department_and_doctor(
        self,
        *,
        department_id: str,
        doctor_id: str,
    ) -> None:
        department = self.department_repo.get_by_id(department_id)
        if not department or not department.get("isActive", False):
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="Slots can only be assigned to active departments.",
            )

        doctor = self.doctor_repo.get_by_id(doctor_id)
        if not doctor or not doctor.get("isActive", False):
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="Slots can only be assigned to active doctors.",
            )

        if doctor.get("departmentId") != department_id:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="The selected doctor does not belong to that department.",
            )

    def _build_slot_id(
        self,
        *,
        doctor_id: str,
        slot_date: str,
        start_time: str,
    ) -> str:
        sanitized_date = re.sub(r"[^0-9]", "", slot_date)
        sanitized_time = re.sub(r"[^0-9]", "", start_time)
        return f"slot-{doctor_id}-{sanitized_date}-{sanitized_time}"
