from __future__ import annotations

from datetime import date
import re

from fastapi import HTTPException, status

from app.repositories.appointment_repo import AppointmentRepository
from app.repositories.department_repo import DepartmentRepository
from app.repositories.doctor_repo import DoctorRepository
from app.repositories.user_repo import UserRepository
from app.schemas.admin_doctor import (
    AdminDoctorCreateRequest,
    AdminDoctorUpdateRequest,
)
from app.services.booking_reference_cache import invalidate_booking_reference_cache


class AdminDoctorService:
    def __init__(
        self,
        *,
        doctor_repo: DoctorRepository,
        department_repo: DepartmentRepository,
        appointment_repo: AppointmentRepository,
        user_repo: UserRepository,
    ) -> None:
        self.doctor_repo = doctor_repo
        self.department_repo = department_repo
        self.appointment_repo = appointment_repo
        self.user_repo = user_repo

    def list_doctors(self, *, limit: int = 200, offset: int = 0) -> list[dict]:
        doctors = self.doctor_repo.list_all(limit=limit, offset=offset)
        user_lookup = self.user_repo.list_by_ids(
            [str(item.get("userId", "")) for item in doctors]
        )
        return [
            self._enrich_doctor(item, user_lookup=user_lookup)
            for item in doctors
        ]

    def create_doctor(self, payload: AdminDoctorCreateRequest) -> dict:
        department = self.department_repo.get_by_id(payload.department_id)
        if not department or not department.get("isActive", False):
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="Doctors can only be assigned to active departments.",
            )

        doctor_id = self._slugify(payload.full_name)
        existing = self.doctor_repo.get_by_id(doctor_id)
        if existing:
            raise HTTPException(
                status_code=status.HTTP_409_CONFLICT,
                detail="A doctor with that name already exists.",
            )

        if payload.user_id:
            linked_doctor = self.doctor_repo.get_by_user_id(payload.user_id.strip())
            if linked_doctor:
                raise HTTPException(
                    status_code=status.HTTP_409_CONFLICT,
                    detail="That app account is already linked to another doctor profile.",
                )

        doctor = self.doctor_repo.create(
            doctor_id,
            {
                "departmentId": payload.department_id,
                "fullName": payload.full_name.strip(),
                "userId": payload.user_id.strip() if payload.user_id else None,
                "gender": payload.gender,
                "specialty": payload.specialty,
                "bio": payload.bio,
                "consultationMode": payload.consultation_mode,
                "yearsOfExperience": payload.years_of_experience,
                "isActive": payload.is_active,
            },
        )
        self._sync_linked_user(
            user_id=doctor.get("userId"),
            full_name=doctor.get("fullName"),
            gender=doctor.get("gender"),
            is_active=bool(doctor.get("isActive", True)),
        )
        invalidate_booking_reference_cache()
        return self._enrich_doctor(doctor)

    def update_doctor(
        self,
        doctor_id: str,
        payload: AdminDoctorUpdateRequest,
    ) -> dict:
        existing = self.doctor_repo.get_by_id(doctor_id)
        if not existing:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Doctor not found.",
            )

        department_id = payload.department_id or existing.get("departmentId")
        department = self.department_repo.get_by_id(department_id)
        if not department or not department.get("isActive", False):
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="Doctors can only be assigned to active departments.",
            )

        updates: dict[str, object] = {}
        if payload.department_id is not None:
            updates["departmentId"] = payload.department_id
        if payload.full_name is not None:
            updates["fullName"] = payload.full_name.strip()
        if payload.user_id is not None:
            next_user_id = payload.user_id.strip() or None
            if next_user_id:
                linked_doctor = self.doctor_repo.get_by_user_id(next_user_id)
                if linked_doctor and linked_doctor.get("id") != doctor_id:
                    raise HTTPException(
                        status_code=status.HTTP_409_CONFLICT,
                        detail="That app account is already linked to another doctor profile.",
                    )
            updates["userId"] = next_user_id
        if payload.gender is not None:
            updates["gender"] = payload.gender
        if payload.specialty is not None:
            updates["specialty"] = payload.specialty
        if payload.bio is not None:
            updates["bio"] = payload.bio
        if payload.consultation_mode is not None:
            updates["consultationMode"] = payload.consultation_mode
        if payload.years_of_experience is not None:
            updates["yearsOfExperience"] = payload.years_of_experience
        if payload.is_active is not None:
            if (
                payload.is_active is False
                and existing.get("isActive", False)
                and not payload.force_deactivate
            ):
                future_bookings = self.appointment_repo.count_future_active_for_doctor(
                    doctor_id,
                    from_date=date.today().isoformat(),
                )
                if future_bookings > 0:
                    raise HTTPException(
                        status_code=status.HTTP_409_CONFLICT,
                        detail=(
                            f'This doctor still has {future_bookings} future booked '
                            'appointment(s). Deactivate only if the care team has already '
                            'made alternate arrangements.'
                        ),
                    )
            updates["isActive"] = payload.is_active

        if not updates:
            return existing

        doctor = self.doctor_repo.update(doctor_id, updates)
        self._sync_linked_user(
            user_id=doctor.get("userId"),
            full_name=doctor.get("fullName"),
            gender=doctor.get("gender"),
            is_active=bool(doctor.get("isActive", True)),
        )
        invalidate_booking_reference_cache()
        return self._enrich_doctor(doctor)

    def search_linkable_users_by_email(
        self,
        email_query: str,
        *,
        exclude_doctor_id: str | None = None,
    ) -> list[dict]:
        candidates = self.user_repo.search_by_email_prefix(email_query)
        linked_doctors = {
            item.get("userId"): item
            for item in self.doctor_repo.list_by_user_ids(
                [str(candidate["uid"]) for candidate in candidates]
            )
        }
        results: list[dict] = []

        for candidate in candidates:
            if candidate.get("role") == "admin":
                continue

            linked_doctor = linked_doctors.get(candidate["uid"])
            if linked_doctor and linked_doctor.get("id") != exclude_doctor_id:
                continue

            results.append(
                {
                    "uid": candidate["uid"],
                    "fullName": candidate.get("fullName"),
                    "email": candidate.get("email"),
                    "role": candidate.get("role"),
                    "status": candidate.get("status"),
                    "gender": candidate.get("gender"),
                }
            )

        return results

    def _slugify(self, value: str) -> str:
        slug = re.sub(r"[^a-z0-9]+", "-", value.strip().lower()).strip("-")
        if not slug:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="Doctor name must contain letters or numbers.",
            )
        return slug

    def _sync_linked_user(
        self,
        *,
        user_id: str | None,
        full_name: str | None,
        gender: str | None,
        is_active: bool,
    ) -> None:
        if not user_id:
            return

        payload: dict[str, object] = {
            "role": "doctor",
            "status": "active" if is_active else "inactive",
        }
        if full_name:
            payload["fullName"] = full_name
        if gender:
            payload["gender"] = gender
        self.user_repo.upsert(user_id, payload)

    def _enrich_doctor(
        self,
        doctor: dict,
        *,
        user_lookup: dict[str, dict] | None = None,
    ) -> dict:
        user_id = doctor.get("userId")
        if not user_id:
            return doctor

        user_record = (user_lookup or {}).get(str(user_id))
        if user_record is None:
            user_record = self.user_repo.get_by_id(str(user_id)) or {}
        if not user_record:
            return doctor

        enriched = dict(doctor)
        if not enriched.get("gender") and user_record.get("gender"):
            enriched["gender"] = user_record.get("gender")
        if user_record.get("fullName"):
            enriched["linkedAccountName"] = user_record.get("fullName")
        if user_record.get("email"):
            enriched["linkedAccountEmail"] = user_record.get("email")
        return enriched
