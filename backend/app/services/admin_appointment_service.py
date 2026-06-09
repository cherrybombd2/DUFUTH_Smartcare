from __future__ import annotations

from app.repositories.appointment_repo import AppointmentRepository


class AdminAppointmentService:
    def __init__(
        self,
        *,
        appointment_repo: AppointmentRepository,
    ) -> None:
        self.appointment_repo = appointment_repo

    def list_appointments(
        self,
        *,
        department_id: str | None = None,
        doctor_id: str | None = None,
        appointment_date: str | None = None,
        status: str | None = None,
        limit: int = 200,
        offset: int = 0,
    ) -> list[dict]:
        return self.appointment_repo.list_all(
            department_id=department_id,
            doctor_id=doctor_id,
            appointment_date=appointment_date,
            status=status,
            limit=limit,
            offset=offset,
        )
