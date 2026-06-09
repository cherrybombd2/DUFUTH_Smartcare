from __future__ import annotations

from fastapi import APIRouter, Depends, Query, Response, status

from app.core.config import get_settings
from app.core.dependencies import get_booking_service, get_current_auth_user
from app.core.http_cache import set_cache_headers
from app.core.pagination import PaginationParams, get_pagination_params
from app.core.security import AuthenticatedUser
from app.schemas.booking import (
    AppointmentCancelResponse,
    AppointmentCreateRequest,
    AppointmentListResponse,
    AppointmentRescheduleRequest,
    AppointmentRescheduleResponse,
    AppointmentResponse,
    AvailabilitySlotResponse,
    DepartmentResponse,
    DoctorResponse,
)
from app.services.booking_service import BookingService


router = APIRouter()
settings = get_settings()


def _patient_appointment_list_item(appointment: dict) -> dict:
    return {
        "id": appointment.get("id"),
        "departmentId": appointment.get("departmentId"),
        "departmentName": appointment.get("departmentName"),
        "doctorId": appointment.get("doctorId"),
        "doctorName": appointment.get("doctorName"),
        "doctorGender": appointment.get("doctorGender"),
        "slotId": appointment.get("slotId"),
        "appointmentDate": appointment.get("appointmentDate"),
        "startTime": appointment.get("startTime"),
        "endTime": appointment.get("endTime"),
        "status": appointment.get("status"),
    }


@router.get("/departments", response_model=list[DepartmentResponse])
def list_departments(
    response: Response,
    pagination: PaginationParams = Depends(get_pagination_params),
    booking_service: BookingService = Depends(get_booking_service),
) -> list[DepartmentResponse]:
    set_cache_headers(
        response,
        max_age_seconds=settings.reference_cache_max_age_seconds,
    )
    return [
        DepartmentResponse.model_validate(item)
        for item in booking_service.list_departments(
            limit=pagination.limit,
            offset=pagination.offset,
        )
    ]


@router.get("/doctors", response_model=list[DoctorResponse])
def list_doctors(
    response: Response,
    department_id: str | None = Query(default=None),
    pagination: PaginationParams = Depends(get_pagination_params),
    booking_service: BookingService = Depends(get_booking_service),
) -> list[DoctorResponse]:
    set_cache_headers(
        response,
        max_age_seconds=settings.reference_cache_max_age_seconds,
    )
    return [
        DoctorResponse.model_validate(item)
        for item in booking_service.list_doctors(
            department_id=department_id,
            limit=pagination.limit,
            offset=pagination.offset,
        )
    ]


@router.get("/availability-slots", response_model=list[AvailabilitySlotResponse])
def list_availability_slots(
    response: Response,
    department_id: str | None = Query(default=None),
    doctor_id: str | None = Query(default=None),
    slot_date: str | None = Query(default=None, alias="date"),
    pagination: PaginationParams = Depends(get_pagination_params),
    booking_service: BookingService = Depends(get_booking_service),
) -> list[AvailabilitySlotResponse]:
    set_cache_headers(
        response,
        max_age_seconds=60,
    )
    return [
        AvailabilitySlotResponse.model_validate(item)
        for item in booking_service.list_availability_slots(
            department_id=department_id,
            doctor_id=doctor_id,
            slot_date=slot_date,
            limit=pagination.limit,
            offset=pagination.offset,
        )
    ]


@router.post(
    "/appointments",
    response_model=AppointmentResponse,
    status_code=status.HTTP_201_CREATED,
)
def create_appointment(
    payload: AppointmentCreateRequest,
    auth_user: AuthenticatedUser = Depends(get_current_auth_user),
    booking_service: BookingService = Depends(get_booking_service),
) -> AppointmentResponse:
    appointment = booking_service.create_appointment(
        auth_user=auth_user,
        payload=payload,
    )
    return AppointmentResponse.model_validate(appointment)


@router.get("/appointments/me", response_model=list[AppointmentListResponse])
def list_my_appointments(
    pagination: PaginationParams = Depends(get_pagination_params),
    auth_user: AuthenticatedUser = Depends(get_current_auth_user),
    booking_service: BookingService = Depends(get_booking_service),
) -> list[AppointmentListResponse]:
    return [
        AppointmentListResponse.model_validate(_patient_appointment_list_item(item))
        for item in booking_service.list_patient_appointments(
            auth_user.uid,
            limit=pagination.limit,
            offset=pagination.offset,
        )
    ]


@router.post(
    "/appointments/{appointment_id}/cancel",
    response_model=AppointmentCancelResponse,
)
def cancel_appointment(
    appointment_id: str,
    auth_user: AuthenticatedUser = Depends(get_current_auth_user),
    booking_service: BookingService = Depends(get_booking_service),
) -> AppointmentCancelResponse:
    appointment = booking_service.cancel_appointment(
        auth_user=auth_user,
        appointment_id=appointment_id,
    )
    return AppointmentCancelResponse.model_validate(appointment)


@router.post(
    "/appointments/{appointment_id}/reschedule",
    response_model=AppointmentRescheduleResponse,
)
def reschedule_appointment(
    appointment_id: str,
    payload: AppointmentRescheduleRequest,
    auth_user: AuthenticatedUser = Depends(get_current_auth_user),
    booking_service: BookingService = Depends(get_booking_service),
) -> AppointmentRescheduleResponse:
    appointment = booking_service.reschedule_appointment(
        auth_user=auth_user,
        appointment_id=appointment_id,
        payload=payload,
    )
    return AppointmentRescheduleResponse.model_validate(appointment)
