from __future__ import annotations

from datetime import datetime, timedelta, timezone
from uuid import uuid4

from fastapi import HTTPException, status

from app.core.security import AuthenticatedUser
from app.repositories.appointment_repo import AppointmentRepository
from app.repositories.availability_slot_repo import AvailabilitySlotRepository
from app.repositories.department_repo import DepartmentRepository
from app.repositories.doctor_repo import DoctorRepository
from app.repositories.patient_repo import PatientRepository
from app.repositories.reminder_repo import ReminderRepository
from app.repositories.user_repo import UserRepository
from app.schemas.booking import AppointmentCreateRequest
from app.services.booking_reference_cache import get_or_set_reference
from app.services.notification_service import NotificationService

LOCAL_TIMEZONE = timezone(timedelta(hours=1))


class BookingService:
    def __init__(
        self,
        *,
        department_repo: DepartmentRepository,
        doctor_repo: DoctorRepository,
        slot_repo: AvailabilitySlotRepository,
        appointment_repo: AppointmentRepository,
        user_repo: UserRepository,
        patient_repo: PatientRepository,
        reminder_repo: ReminderRepository,
        notification_service: NotificationService,
    ) -> None:
        self.department_repo = department_repo
        self.doctor_repo = doctor_repo
        self.slot_repo = slot_repo
        self.appointment_repo = appointment_repo
        self.user_repo = user_repo
        self.patient_repo = patient_repo
        self.reminder_repo = reminder_repo
        self.notification_service = notification_service

    def list_departments(
        self,
        *,
        limit: int = 200,
        offset: int = 0,
    ) -> list[dict]:
        return get_or_set_reference(
            f"departments:active:{limit}:{offset}",
            lambda: self.department_repo.list_active(limit=limit, offset=offset),
        )

    def list_doctors(
        self,
        department_id: str | None = None,
        *,
        limit: int = 200,
        offset: int = 0,
    ) -> list[dict]:
        cache_key = f"doctors:{department_id or 'all'}"
        full_cache_key = f"{cache_key}:{limit}:{offset}"

        if department_id:
            department = self.department_repo.get_by_id(department_id)
            if not department or not department.get("isActive", False):
                return []

        doctors = get_or_set_reference(
            full_cache_key,
            lambda: self.doctor_repo.list_active(
                department_id=department_id,
                limit=limit,
                offset=offset,
            ),
        )
        if department_id:
            return doctors

        active_department_ids = {
            item["id"]
            for item in self.department_repo.list_active(limit=500, offset=0)
        }
        return [
            item
            for item in doctors
            if item.get("departmentId") in active_department_ids
        ]

    def list_availability_slots(
        self,
        *,
        department_id: str | None = None,
        doctor_id: str | None = None,
        slot_date: str | None = None,
        limit: int = 200,
        offset: int = 0,
    ) -> list[dict]:
        if department_id:
            department = self.department_repo.get_by_id(department_id)
            if not department or not department.get("isActive", False):
                return []

        if doctor_id:
            doctor = self.doctor_repo.get_by_id(doctor_id)
            if not doctor or not doctor.get("isActive", False):
                return []
            if department_id and doctor.get("departmentId") != department_id:
                return []

        slots = self.slot_repo.list_available(
            department_id=department_id,
            doctor_id=doctor_id,
            slot_date=slot_date,
            limit=limit,
            offset=offset,
        )
        slots = self._filter_elapsed_slots(slots)
        if department_id or doctor_id:
            return slots

        active_department_ids = {
            item["id"]
            for item in self.department_repo.list_active(limit=500, offset=0)
        }
        active_doctor_ids = {
            item["id"]
            for item in self.doctor_repo.list_active(limit=500, offset=0)
            if item.get("departmentId") in active_department_ids
        }
        return [
            slot
            for slot in slots
            if slot.get("departmentId") in active_department_ids
            and slot.get("doctorId") in active_doctor_ids
        ]

    def _filter_elapsed_slots(self, slots: list[dict]) -> list[dict]:
        now = datetime.now(LOCAL_TIMEZONE)
        return [
            slot
            for slot in slots
            if not self._slot_has_elapsed(slot, now=now)
        ]

    def _slot_has_elapsed(self, slot: dict, *, now: datetime) -> bool:
        slot_date = str(slot.get("date", "")).strip()
        end_time = str(slot.get("endTime", "")).strip()
        if not slot_date or not end_time:
            return False

        try:
            slot_end = datetime.fromisoformat(
                f"{slot_date}T{end_time}:00"
            ).replace(tzinfo=LOCAL_TIMEZONE)
        except ValueError:
            return False

        return slot_end <= now

    def _ensure_slot_is_not_in_past(self, slot: dict) -> None:
        if self._slot_has_elapsed(slot, now=datetime.now(LOCAL_TIMEZONE)):
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="This time slot has already passed. Please choose a later time.",
            )

    def list_patient_appointments(
        self,
        uid: str,
        *,
        limit: int = 200,
        offset: int = 0,
    ) -> list[dict]:
        appointments = self.appointment_repo.list_for_patient(uid, limit=limit, offset=offset)
        doctor_lookup = {
            doctor_id: self.doctor_repo.get_by_id(doctor_id) or {}
            for doctor_id in {
                str(item.get("doctorId", "")).strip()
                for item in appointments
                if str(item.get("doctorId", "")).strip()
            }
        }
        return [
            {
                **item,
                "doctorGender": (doctor_lookup.get(str(item.get("doctorId", "")).strip()) or {}).get(
                    "gender"
                ),
            }
            for item in appointments
        ]


    def cancel_appointment(self, *, auth_user: AuthenticatedUser, appointment_id: str) -> dict:
        appointment = self.appointment_repo.get_by_id(appointment_id)
        if not appointment:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Appointment not found.",
            )
        if appointment.get("patientUid") != auth_user.uid:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="You can only cancel your own appointments.",
            )
        if appointment.get("status") == "cancelled":
            return appointment

        slot_id = appointment.get("slotId")
        if slot_id:
            try:
                self.slot_repo.mark_available(slot_id)
            except ValueError:
                pass

        cancelled_appointment = self.appointment_repo.update(
            appointment_id,
            {
                "status": "cancelled",
            },
        )
        patient = self.user_repo.get_by_id(str(cancelled_appointment.get("patientUid", ""))) or {}
        doctor = self.doctor_repo.get_by_id(str(cancelled_appointment.get("doctorId", ""))) or {}
        self._cancel_reminder(cancelled_appointment, patient=patient, doctor=doctor)
        self._send_cancellation_notifications(
            cancelled_appointment,
            patient=patient,
            doctor=doctor,
        )
        return cancelled_appointment

    def reschedule_appointment(
        self,
        *,
        auth_user: AuthenticatedUser,
        appointment_id: str,
        payload: AppointmentCreateRequest,
    ) -> dict:
        appointment = self.appointment_repo.get_by_id(appointment_id)
        if not appointment:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Appointment not found.",
            )
        if appointment.get("patientUid") != auth_user.uid:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="You can only reschedule your own appointments.",
            )
        if appointment.get("status") == "cancelled":
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="Cancelled appointments cannot be rescheduled.",
            )
        if appointment.get("departmentId") != payload.department_id:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="Rescheduling must stay within the original department.",
            )

        department = self.department_repo.get_by_id(payload.department_id)
        if not department or not department.get("isActive", False):
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Department not found.",
            )

        doctor = self.doctor_repo.get_by_id(payload.doctor_id)
        if not doctor or not doctor.get("isActive", False):
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Doctor not found.",
            )
        if doctor.get("departmentId") != payload.department_id:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="The selected doctor does not belong to that department.",
            )

        slot = self.slot_repo.get_by_id(payload.slot_id)
        if not slot:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Availability slot not found.",
            )
        if slot.get("departmentId") != payload.department_id:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="The selected slot does not belong to that department.",
            )
        if slot.get("doctorId") != payload.doctor_id:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="The selected slot does not belong to that doctor.",
            )
        if slot.get("status") != "available":
            raise HTTPException(
                status_code=status.HTTP_409_CONFLICT,
                detail="This time slot is no longer available.",
            )
        self._ensure_slot_is_not_in_past(slot)

        try:
            self.slot_repo.mark_booked(
                payload.slot_id,
                patient_uid=auth_user.uid,
                appointment_id=appointment_id,
            )
        except ValueError as exc:
            raise HTTPException(
                status_code=status.HTTP_409_CONFLICT,
                detail=str(exc),
            ) from exc

        old_slot_id = appointment.get("slotId")
        if old_slot_id and old_slot_id != payload.slot_id:
            try:
                self.slot_repo.mark_available(old_slot_id)
            except ValueError:
                pass

        updated_appointment = self.appointment_repo.update(
            appointment_id,
            {
                "departmentId": department["id"],
                "departmentName": department.get("name"),
                "doctorId": doctor["id"],
                "doctorName": doctor.get("fullName"),
                "slotId": slot["id"],
                "appointmentDate": slot.get("date"),
                "startTime": slot.get("startTime"),
                "endTime": slot.get("endTime"),
                "status": "booked",
            },
        )
        patient = self.user_repo.get_by_id(str(updated_appointment.get("patientUid", ""))) or {}
        self._sync_reminder(updated_appointment, patient=patient, doctor=doctor)
        self._sync_doctor_alert(
            updated_appointment,
            alert_type="appointment_rescheduled",
            title="Appointment rescheduled",
            message=(
                f"{patient.get('fullName') or 'A patient'} moved the visit to "
                f"{updated_appointment.get('appointmentDate')} at {updated_appointment.get('startTime')}."
            ),
            patient=patient,
            doctor=doctor,
        )
        self._send_reschedule_notifications(
            updated_appointment,
            patient=patient,
            doctor=doctor,
        )
        return updated_appointment

    def create_appointment(
        self,
        *,
        auth_user: AuthenticatedUser,
        payload: AppointmentCreateRequest,
    ) -> dict:
        user_record = self.user_repo.get_by_id(auth_user.uid)
        patient_record = self.patient_repo.get_by_user_id(auth_user.uid)
        if not user_record or not patient_record:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="Complete your patient profile before booking an appointment.",
            )

        department = self.department_repo.get_by_id(payload.department_id)
        if not department or not department.get("isActive", False):
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Department not found.",
            )

        doctor = self.doctor_repo.get_by_id(payload.doctor_id)
        if not doctor or not doctor.get("isActive", False):
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Doctor not found.",
            )
        if doctor.get("departmentId") != payload.department_id:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="The selected doctor does not belong to that department.",
            )

        slot = self.slot_repo.get_by_id(payload.slot_id)
        if not slot:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Availability slot not found.",
            )
        if slot.get("departmentId") != payload.department_id:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="The selected slot does not belong to that department.",
            )
        if slot.get("doctorId") != payload.doctor_id:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="The selected slot does not belong to that doctor.",
            )
        if slot.get("status") != "available":
            raise HTTPException(
                status_code=status.HTTP_409_CONFLICT,
                detail="This time slot is no longer available.",
            )
        self._ensure_slot_is_not_in_past(slot)

        appointment_id = f"appt_{uuid4().hex[:12]}"

        try:
            self.slot_repo.mark_booked(
                payload.slot_id,
                patient_uid=auth_user.uid,
                appointment_id=appointment_id,
            )
        except ValueError as exc:
            raise HTTPException(
                status_code=status.HTTP_409_CONFLICT,
                detail=str(exc),
            ) from exc

        appointment = self.appointment_repo.create(
            {
                "id": appointment_id,
                "patientUid": auth_user.uid,
                "departmentId": department["id"],
                "departmentName": department.get("name"),
                "doctorId": doctor["id"],
                "doctorName": doctor.get("fullName"),
                "slotId": slot["id"],
                "appointmentDate": slot.get("date"),
                "startTime": slot.get("startTime"),
                "endTime": slot.get("endTime"),
                "status": "booked",
            }
        )
        self._sync_reminder(appointment, patient=user_record, doctor=doctor)
        self._send_booking_notifications(appointment, patient=user_record, doctor=doctor)

        return appointment

    def _sync_reminder(
        self,
        appointment: dict,
        *,
        patient: dict | None = None,
        doctor: dict | None = None,
    ) -> None:
        reminder_id = f"rem_{appointment['id']}"
        remind_at = self._build_remind_at(
            appointment_date=str(appointment.get("appointmentDate", "")),
            start_time=str(appointment.get("startTime", "")),
        )
        patient = patient or self.user_repo.get_by_id(str(appointment.get("patientUid", ""))) or {}
        self.reminder_repo.upsert(
            reminder_id,
            {
                "appointmentId": appointment["id"],
                "patientUid": appointment.get("patientUid"),
                "patientName": patient.get("fullName"),
                "departmentName": appointment.get("departmentName"),
                "doctorName": appointment.get("doctorName"),
                "doctorGender": doctor.get("gender"),
                "appointmentDate": appointment.get("appointmentDate"),
                "startTime": appointment.get("startTime"),
                "endTime": appointment.get("endTime"),
                "remindAt": remind_at,
                "title": "Upcoming appointment reminder",
                "message": (
                    f"You have an appointment with {appointment.get('doctorName')} "
                    f"on {appointment.get('appointmentDate')} at {appointment.get('startTime')}."
                ),
                "type": "appointment_reminder",
                "status": "pending",
                "deliveryStatus": "pending",
                "sentAt": None,
            },
        )
        self._sync_doctor_alert(
            appointment,
            alert_type="new_booking",
            title="New appointment booked",
            message=(
                f"{patient.get('fullName') or 'A patient'} booked {appointment.get('appointmentDate')} "
                f"at {appointment.get('startTime')} with {appointment.get('departmentName')}."
            ),
            patient=patient,
            doctor=doctor,
        )

    def _cancel_reminder(
        self,
        appointment: dict,
        *,
        patient: dict | None = None,
        doctor: dict | None = None,
    ) -> None:
        reminder_id = f"rem_{appointment['id']}"
        existing = self.reminder_repo.get_by_id(reminder_id)
        if not existing:
            pass
        else:
            self.reminder_repo.update(
                reminder_id,
                {
                    "status": "cancelled",
                    "deliveryStatus": "cancelled",
                },
            )

        patient = patient or self.user_repo.get_by_id(str(appointment.get("patientUid", ""))) or {}
        self._sync_doctor_alert(
            appointment,
            alert_type="appointment_cancelled",
            title="Appointment cancelled",
            message=(
                f"{patient.get('fullName') or 'A patient'} cancelled the visit on "
                f"{appointment.get('appointmentDate')} at {appointment.get('startTime')}."
            ),
            patient=patient,
            doctor=doctor,
        )

    def _build_remind_at(self, *, appointment_date: str, start_time: str) -> str:
        try:
            appointment_dt = datetime.fromisoformat(
                f"{appointment_date}T{start_time}:00+00:00"
            )
        except ValueError:
            return datetime.now(timezone.utc).isoformat()

        now = datetime.now(timezone.utc)
        if appointment_dt - now > timedelta(hours=24):
            remind_at = appointment_dt - timedelta(hours=24)
        elif appointment_dt - now > timedelta(hours=2):
            remind_at = appointment_dt - timedelta(hours=2)
        else:
            remind_at = appointment_dt
        return remind_at.isoformat()

    def _sync_doctor_alert(
        self,
        appointment: dict,
        *,
        alert_type: str,
        title: str,
        message: str,
        patient: dict | None = None,
        doctor: dict | None = None,
    ) -> None:
        doctor = doctor or self.doctor_repo.get_by_id(str(appointment.get("doctorId", ""))) or {}
        doctor_user_uid = doctor.get("userId")
        if not doctor_user_uid:
            return

        patient = patient or self.user_repo.get_by_id(str(appointment.get("patientUid", ""))) or {}
        patient_profile = self.patient_repo.get_by_user_id(
            str(appointment.get("patientUid", ""))
        ) or {}
        alert_id = f"doc_alert_{appointment['id']}"
        self.reminder_repo.upsert(
            alert_id,
            {
                "appointmentId": appointment["id"],
                "patientUid": appointment.get("patientUid"),
                "patientName": patient.get("fullName"),
                "patientGender": patient_profile.get("gender") or patient.get("gender"),
                "doctorUserUid": doctor_user_uid,
                "departmentName": appointment.get("departmentName"),
                "doctorName": appointment.get("doctorName"),
                "appointmentDate": appointment.get("appointmentDate"),
                "startTime": appointment.get("startTime"),
                "endTime": appointment.get("endTime"),
                "remindAt": datetime.now(timezone.utc).isoformat(),
                "title": title,
                "message": message,
                "type": alert_type,
                "status": "pending",
            },
        )

    def _send_booking_notifications(
        self,
        appointment: dict,
        *,
        patient: dict | None = None,
        doctor: dict | None = None,
    ) -> None:
        patient_name = self._patient_name(appointment, patient=patient)
        self.notification_service.send_to_user(
            user_uid=str(appointment.get("patientUid", "")),
            title="Appointment booked",
            body=(
                f"Your visit with {appointment.get('doctorName')} on "
                f"{appointment.get('appointmentDate')} at {appointment.get('startTime')} is confirmed."
            ),
            data={
                "event": "appointment_booked",
                "appointmentId": str(appointment.get("id", "")),
            },
        )
        doctor_user_uid = self._doctor_user_uid(appointment, doctor=doctor)
        if doctor_user_uid:
            self.notification_service.send_to_user(
                user_uid=doctor_user_uid,
                title="New patient booking",
                body=(
                    f"{patient_name} booked {appointment.get('appointmentDate')} at "
                    f"{appointment.get('startTime')}."
                ),
                data={
                    "event": "doctor_new_booking",
                    "appointmentId": str(appointment.get("id", "")),
                },
            )

    def _send_cancellation_notifications(
        self,
        appointment: dict,
        *,
        patient: dict | None = None,
        doctor: dict | None = None,
    ) -> None:
        patient_name = self._patient_name(appointment, patient=patient)
        self.notification_service.send_to_user(
            user_uid=str(appointment.get("patientUid", "")),
            title="Appointment cancelled",
            body=(
                f"Your appointment with {appointment.get('doctorName')} on "
                f"{appointment.get('appointmentDate')} at {appointment.get('startTime')} was cancelled."
            ),
            data={
                "event": "appointment_cancelled",
                "appointmentId": str(appointment.get("id", "")),
            },
        )
        doctor_user_uid = self._doctor_user_uid(appointment, doctor=doctor)
        if doctor_user_uid:
            self.notification_service.send_to_user(
                user_uid=doctor_user_uid,
                title="Patient cancelled appointment",
                body=(
                    f"{patient_name} cancelled the visit on {appointment.get('appointmentDate')} at "
                    f"{appointment.get('startTime')}."
                ),
                data={
                    "event": "doctor_appointment_cancelled",
                    "appointmentId": str(appointment.get("id", "")),
                },
            )

    def _send_reschedule_notifications(
        self,
        appointment: dict,
        *,
        patient: dict | None = None,
        doctor: dict | None = None,
    ) -> None:
        patient_name = self._patient_name(appointment, patient=patient)
        self.notification_service.send_to_user(
            user_uid=str(appointment.get("patientUid", "")),
            title="Appointment rescheduled",
            body=(
                f"Your visit with {appointment.get('doctorName')} was moved to "
                f"{appointment.get('appointmentDate')} at {appointment.get('startTime')}."
            ),
            data={
                "event": "appointment_rescheduled",
                "appointmentId": str(appointment.get("id", "")),
            },
        )
        doctor_user_uid = self._doctor_user_uid(appointment, doctor=doctor)
        if doctor_user_uid:
            self.notification_service.send_to_user(
                user_uid=doctor_user_uid,
                title="Patient rescheduled visit",
                body=(
                    f"{patient_name} moved the visit to {appointment.get('appointmentDate')} at "
                    f"{appointment.get('startTime')}."
                ),
                data={
                    "event": "doctor_appointment_rescheduled",
                    "appointmentId": str(appointment.get("id", "")),
                },
            )

    def _patient_name(self, appointment: dict, *, patient: dict | None = None) -> str:
        patient = patient or self.user_repo.get_by_id(str(appointment.get("patientUid", ""))) or {}
        return str(patient.get("fullName") or "A patient")

    def _doctor_user_uid(
        self,
        appointment: dict,
        *,
        doctor: dict | None = None,
    ) -> str | None:
        doctor = doctor or self.doctor_repo.get_by_id(str(appointment.get("doctorId", ""))) or {}
        doctor_user_uid = doctor.get("userId")
        return str(doctor_user_uid) if doctor_user_uid else None
