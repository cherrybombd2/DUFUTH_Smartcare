from __future__ import annotations

from datetime import datetime

from fastapi import HTTPException, status

from app.core.security import AuthenticatedUser
from app.repositories.appointment_repo import AppointmentRepository
from app.repositories.doctor_repo import DoctorRepository
from app.repositories.patient_repo import PatientRepository
from app.repositories.reminder_repo import ReminderRepository
from app.repositories.user_repo import UserRepository
from app.schemas.reminder import ReminderUpdateRequest


class ReminderService:
    def __init__(
        self,
        *,
        reminder_repo: ReminderRepository,
        patient_repo: PatientRepository,
        user_repo: UserRepository,
        appointment_repo: AppointmentRepository,
        doctor_repo: DoctorRepository,
    ) -> None:
        self.reminder_repo = reminder_repo
        self.patient_repo = patient_repo
        self.user_repo = user_repo
        self.appointment_repo = appointment_repo
        self.doctor_repo = doctor_repo

    def list_patient_reminders(
        self,
        uid: str,
        *,
        limit: int = 200,
        offset: int = 0,
    ) -> list[dict]:
        reminders = self.reminder_repo.list_for_patient(uid, limit=limit, offset=offset)
        return [
            self._enrich_reminder(item)
            for item in reminders
            if self._is_patient_visible_reminder(item)
            and self._is_current_reminder(item)
        ]

    def _is_patient_visible_reminder(self, reminder: dict) -> bool:
        return str(reminder.get("type", "")).strip().lower() == "appointment_reminder"

    def list_doctor_alerts(
        self,
        doctor_user_uid: str,
        *,
        limit: int = 200,
        offset: int = 0,
    ) -> list[dict]:
        reminders = self.reminder_repo.list_for_doctor(
            doctor_user_uid,
            limit=limit,
            offset=offset,
        )
        return [
            self._enrich_reminder(item)
            for item in reminders
            if self._is_current_reminder(item)
        ]

    def update_reminder(
        self,
        *,
        auth_user: AuthenticatedUser,
        reminder_id: str,
        payload: ReminderUpdateRequest,
    ) -> dict:
        reminder = self.reminder_repo.get_by_id(reminder_id)
        if not reminder:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Reminder not found.",
            )
        if reminder.get("patientUid") != auth_user.uid:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="You can only update your own reminders.",
            )

        normalized_status = payload.status.strip().lower()
        if normalized_status not in {"read", "dismissed"}:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="Reminder status must be either read or dismissed.",
            )
        if reminder.get("status") == "cancelled":
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="Cancelled reminders cannot be updated.",
            )

        return self.reminder_repo.update(reminder_id, {"status": normalized_status})

    def update_doctor_alert(
        self,
        *,
        auth_user: AuthenticatedUser,
        reminder_id: str,
        payload: ReminderUpdateRequest,
    ) -> dict:
        reminder = self.reminder_repo.get_by_id(reminder_id)
        if not reminder:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Doctor alert not found.",
            )
        if reminder.get("doctorUserUid") != auth_user.uid:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="You can only update your own doctor alerts.",
            )

        normalized_status = payload.status.strip().lower()
        if normalized_status not in {"read", "dismissed"}:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="Doctor alert status must be either read or dismissed.",
            )

        return self.reminder_repo.update(reminder_id, {"status": normalized_status})

    def _is_current_reminder(self, reminder: dict) -> bool:
        appointment_start = self._appointment_start_datetime(reminder)
        if appointment_start is not None:
            return appointment_start > self._local_now_naive()

        remind_at = self.reminder_repo._parse_datetime(reminder.get("remindAt"))
        if remind_at is not None:
            return remind_at > datetime.now(remind_at.tzinfo)

        return True

    def _appointment_start_datetime(self, reminder: dict) -> datetime | None:
        date_value = str(reminder.get("appointmentDate", "")).strip()
        time_value = str(reminder.get("startTime", "")).strip()
        if not date_value or not time_value:
            return None

        try:
            return datetime.fromisoformat(f"{date_value}T{time_value}")
        except ValueError:
            return None

    def _local_now_naive(self) -> datetime:
        return datetime.now().replace(second=0, microsecond=0)

    def _enrich_reminder(self, reminder: dict) -> dict:
        patient_uid = str(reminder.get("patientUid", "")).strip()
        if not patient_uid:
            return reminder

        patient_profile = self.patient_repo.get_by_user_id(patient_uid) or {}
        user_record = self.user_repo.get_by_id(patient_uid) or {}
        appointment = self.appointment_repo.get_by_id(str(reminder.get("appointmentId", "")).strip()) or {}
        doctor_record = self.doctor_repo.get_by_id(str(appointment.get("doctorId", "")).strip()) or {}
        return {
            **reminder,
            "patientGender": patient_profile.get("gender") or user_record.get("gender"),
            "patientName": reminder.get("patientName") or user_record.get("fullName"),
            "doctorGender": reminder.get("doctorGender") or doctor_record.get("gender"),
        }
