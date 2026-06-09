from __future__ import annotations

from fastapi import HTTPException, status

from app.repositories.appointment_repo import AppointmentRepository
from app.repositories.availability_slot_repo import AvailabilitySlotRepository
from app.repositories.department_repo import DepartmentRepository
from app.repositories.patient_repo import PatientRepository
from app.repositories.user_repo import UserRepository


class DoctorPortalService:
    def __init__(
        self,
        *,
        appointment_repo: AppointmentRepository,
        slot_repo: AvailabilitySlotRepository,
        department_repo: DepartmentRepository,
        user_repo: UserRepository,
        patient_repo: PatientRepository,
    ) -> None:
        self.appointment_repo = appointment_repo
        self.slot_repo = slot_repo
        self.department_repo = department_repo
        self.user_repo = user_repo
        self.patient_repo = patient_repo

    def get_profile(self, *, doctor_record: dict, user_record: dict) -> dict:
        department = self.department_repo.get_by_id(str(doctor_record.get("departmentId", "")))
        return {
            **doctor_record,
            "departmentName": (department or {}).get(
                "name",
                doctor_record.get("departmentId", ""),
            ),
            "email": user_record.get("email"),
            "gender": user_record.get("gender"),
            "phone": user_record.get("phone"),
            "status": user_record.get("status"),
        }

    def list_appointments(
        self,
        *,
        doctor_record: dict,
        appointment_date: str | None = None,
        status_filter: str | None = None,
        limit: int = 200,
        offset: int = 0,
    ) -> list[dict]:
        appointments = self.appointment_repo.list_for_doctor(
            str(doctor_record.get("id", "")),
            appointment_date=appointment_date,
            status=status_filter,
            limit=limit,
            offset=offset,
        )
        patient_lookup = self.user_repo.list_by_ids(
            [str(item.get("patientUid", "")) for item in appointments]
        )
        return [
            self._enrich_appointment(item, patient_lookup=patient_lookup)
            for item in appointments
        ]

    def get_appointment(
        self,
        *,
        doctor_record: dict,
        appointment_id: str,
    ) -> dict:
        appointment = self.appointment_repo.get_by_id(appointment_id)
        if not appointment or appointment.get("doctorId") != doctor_record.get("id"):
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="Appointment not found for this doctor.",
            )
        return self._enrich_appointment(appointment)

    def list_schedule_slots(
        self,
        *,
        doctor_record: dict,
        slot_date: str | None = None,
        limit: int = 200,
        offset: int = 0,
    ) -> list[dict]:
        department = self.department_repo.get_by_id(str(doctor_record.get("departmentId", "")))
        slots = self.slot_repo.list_all(
            doctor_id=str(doctor_record.get("id", "")),
            slot_date=slot_date,
            limit=limit,
            offset=offset,
        )
        return [
            {
                **item,
                "departmentName": (department or {}).get(
                    "name",
                    item.get("departmentId", ""),
                ),
                "doctorName": doctor_record.get("fullName", "Doctor"),
            }
            for item in slots
        ]

    def _enrich_appointment(
        self,
        appointment: dict,
        *,
        patient_lookup: dict[str, dict] | None = None,
    ) -> dict:
        patient_uid = str(appointment.get("patientUid", ""))
        patient = (patient_lookup or {}).get(patient_uid)
        if patient is None:
            patient = self.user_repo.get_by_id(patient_uid) or {}
        patient_profile = self.patient_repo.get_by_user_id(patient_uid) or {}
        patient_name = (
            patient.get("fullName")
            or patient.get("email")
            or appointment.get("patientUid")
            or "Patient"
        )
        return {
            **appointment,
            "patientName": patient_name,
            "patientGender": patient_profile.get("gender") or patient.get("gender"),
            "patientEmail": patient.get("email"),
            "patientPhone": patient.get("phone"),
        }
