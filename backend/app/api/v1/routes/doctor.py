from __future__ import annotations

from fastapi import APIRouter, Depends

from app.core.dependencies import (
    DoctorAccessContext,
    get_current_doctor_user,
    get_doctor_portal_service,
    get_reminder_service,
)
from app.core.pagination import PaginationParams, get_pagination_params
from app.schemas.doctor_portal import (
    DoctorAppointmentListResponse,
    DoctorAppointmentResponse,
    DoctorProfileResponse,
    DoctorScheduleSlotResponse,
)
from app.schemas.reminder import (
    ReminderListResponse,
    ReminderResponse,
    ReminderUpdateRequest,
)
from app.services.doctor_portal_service import DoctorPortalService
from app.services.reminder_service import ReminderService


router = APIRouter(prefix="/doctor")


def _doctor_appointment_list_item(appointment: dict) -> dict:
    return {
        "id": appointment.get("id"),
        "patientName": appointment.get("patientName"),
        "patientGender": appointment.get("patientGender"),
        "departmentName": appointment.get("departmentName"),
        "doctorId": appointment.get("doctorId"),
        "doctorName": appointment.get("doctorName"),
        "appointmentDate": appointment.get("appointmentDate"),
        "startTime": appointment.get("startTime"),
        "endTime": appointment.get("endTime"),
        "status": appointment.get("status"),
    }


def _doctor_alert_list_item(alert: dict) -> dict:
    return {
        "id": alert.get("id"),
        "patientName": alert.get("patientName"),
        "patientGender": alert.get("patientGender"),
        "departmentName": alert.get("departmentName"),
        "doctorName": alert.get("doctorName"),
        "appointmentDate": alert.get("appointmentDate"),
        "startTime": alert.get("startTime"),
        "remindAt": alert.get("remindAt"),
        "title": alert.get("title"),
        "message": alert.get("message"),
        "type": alert.get("type"),
        "status": alert.get("status"),
    }


@router.get("/health")
def doctor_healthcheck(
    doctor_access: DoctorAccessContext = Depends(get_current_doctor_user),
) -> dict[str, str]:
    return {
        "status": "ok",
        "message": f"Doctor access granted for {doctor_access.auth_user.uid}",
    }


@router.get("/profile", response_model=DoctorProfileResponse)
def get_doctor_profile(
    doctor_access: DoctorAccessContext = Depends(get_current_doctor_user),
    doctor_portal_service: DoctorPortalService = Depends(get_doctor_portal_service),
) -> DoctorProfileResponse:
    return DoctorProfileResponse.model_validate(
        doctor_portal_service.get_profile(
            doctor_record=doctor_access.doctor_record,
            user_record=doctor_access.user_record,
        )
    )


@router.get("/appointments", response_model=list[DoctorAppointmentListResponse])
def list_doctor_appointments(
    date: str | None = None,
    status_filter: str | None = None,
    pagination: PaginationParams = Depends(get_pagination_params),
    doctor_access: DoctorAccessContext = Depends(get_current_doctor_user),
    doctor_portal_service: DoctorPortalService = Depends(get_doctor_portal_service),
) -> list[DoctorAppointmentListResponse]:
    return [
        DoctorAppointmentListResponse.model_validate(_doctor_appointment_list_item(item))
        for item in doctor_portal_service.list_appointments(
            doctor_record=doctor_access.doctor_record,
            appointment_date=date,
            status_filter=status_filter,
            limit=pagination.limit,
            offset=pagination.offset,
        )
    ]


@router.get("/appointments/{appointment_id}", response_model=DoctorAppointmentResponse)
def get_doctor_appointment(
    appointment_id: str,
    doctor_access: DoctorAccessContext = Depends(get_current_doctor_user),
    doctor_portal_service: DoctorPortalService = Depends(get_doctor_portal_service),
) -> DoctorAppointmentResponse:
    return DoctorAppointmentResponse.model_validate(
        doctor_portal_service.get_appointment(
            doctor_record=doctor_access.doctor_record,
            appointment_id=appointment_id,
        )
    )


@router.get("/schedule", response_model=list[DoctorScheduleSlotResponse])
def list_doctor_schedule(
    date: str | None = None,
    pagination: PaginationParams = Depends(get_pagination_params),
    doctor_access: DoctorAccessContext = Depends(get_current_doctor_user),
    doctor_portal_service: DoctorPortalService = Depends(get_doctor_portal_service),
) -> list[DoctorScheduleSlotResponse]:
    return [
        DoctorScheduleSlotResponse.model_validate(item)
        for item in doctor_portal_service.list_schedule_slots(
            doctor_record=doctor_access.doctor_record,
            slot_date=date,
            limit=pagination.limit,
            offset=pagination.offset,
        )
    ]


@router.get("/alerts", response_model=list[ReminderListResponse])
def list_doctor_alerts(
    pagination: PaginationParams = Depends(get_pagination_params),
    doctor_access: DoctorAccessContext = Depends(get_current_doctor_user),
    reminder_service: ReminderService = Depends(get_reminder_service),
) -> list[ReminderListResponse]:
    return [
        ReminderListResponse.model_validate(_doctor_alert_list_item(item))
        for item in reminder_service.list_doctor_alerts(
            doctor_access.auth_user.uid,
            limit=pagination.limit,
            offset=pagination.offset,
        )
    ]


@router.patch("/alerts/{alert_id}", response_model=ReminderResponse)
def update_doctor_alert(
    alert_id: str,
    payload: ReminderUpdateRequest,
    doctor_access: DoctorAccessContext = Depends(get_current_doctor_user),
    reminder_service: ReminderService = Depends(get_reminder_service),
) -> ReminderResponse:
    return ReminderResponse.model_validate(
        reminder_service.update_doctor_alert(
            auth_user=doctor_access.auth_user,
            reminder_id=alert_id,
            payload=payload,
        )
    )
