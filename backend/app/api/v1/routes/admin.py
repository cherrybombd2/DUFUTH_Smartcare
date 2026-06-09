from __future__ import annotations

from fastapi import APIRouter, Depends, Response, status

from app.core.dependencies import (
    get_admin_appointment_service,
    get_admin_availability_slot_service,
    get_admin_content_service,
    get_admin_department_service,
    get_admin_doctor_service,
    get_admin_user_service,
    get_current_admin_user,
    get_expired_slot_cleanup_service,
)
from app.core.pagination import PaginationParams, get_pagination_params
from app.core.security import AuthenticatedUser
from app.schemas.admin_content import (
    AdminFaqCreateRequest,
    AdminFaqResponse,
    AdminFaqUpdateRequest,
    AdminHospitalInfoResponse,
    AdminHospitalInfoUpsertRequest,
)
from app.schemas.admin_availability_slot import (
    AdminAvailabilitySlotBulkCreateRequest,
    AdminAvailabilitySlotCreateRequest,
    AdminAvailabilitySlotListResponse,
    AdminAvailabilitySlotResponse,
    AdminAvailabilitySlotUpdateRequest,
)
from app.schemas.admin_department import (
    AdminDepartmentCreateRequest,
    AdminDepartmentResponse,
    AdminDepartmentUpdateRequest,
)
from app.schemas.admin_doctor import (
    AdminDoctorCreateRequest,
    AdminDoctorResponse,
    AdminDoctorUserLookupResponse,
    AdminDoctorUpdateRequest,
)
from app.schemas.admin_maintenance import (
    AdminExpiredSlotCleanupRequest,
    AdminExpiredSlotCleanupResponse,
)
from app.schemas.admin_user import AdminUserResponse, AdminUserUpdateRequest
from app.schemas.booking import AdminAppointmentListResponse, AppointmentResponse
from app.services.admin_appointment_service import AdminAppointmentService
from app.services.admin_availability_slot_service import AdminAvailabilitySlotService
from app.services.admin_content_service import AdminContentService
from app.services.admin_department_service import AdminDepartmentService
from app.services.admin_doctor_service import AdminDoctorService
from app.services.admin_user_service import AdminUserService
from app.services.expired_slot_cleanup_service import ExpiredSlotCleanupService


router = APIRouter(prefix="/admin")


def _admin_slot_list_item(slot: dict) -> dict:
    return {
        "id": slot.get("id"),
        "departmentId": slot.get("departmentId"),
        "doctorId": slot.get("doctorId"),
        "date": slot.get("date"),
        "startTime": slot.get("startTime"),
        "endTime": slot.get("endTime"),
        "status": slot.get("status"),
    }


def _admin_appointment_list_item(appointment: dict) -> dict:
    return {
        "id": appointment.get("id"),
        "patientUid": appointment.get("patientUid"),
        "departmentName": appointment.get("departmentName"),
        "doctorName": appointment.get("doctorName"),
        "appointmentDate": appointment.get("appointmentDate"),
        "startTime": appointment.get("startTime"),
        "endTime": appointment.get("endTime"),
        "status": appointment.get("status"),
    }


@router.get("/health")
def admin_healthcheck(
    auth_user: AuthenticatedUser = Depends(get_current_admin_user),
) -> dict[str, str]:
    return {
        "status": "ok",
        "message": f"Admin access granted for {auth_user.uid}",
    }


@router.get("/departments", response_model=list[AdminDepartmentResponse])
def list_admin_departments(
    pagination: PaginationParams = Depends(get_pagination_params),
    auth_user: AuthenticatedUser = Depends(get_current_admin_user),
    admin_department_service: AdminDepartmentService = Depends(
        get_admin_department_service
    ),
) -> list[AdminDepartmentResponse]:
    return [
        AdminDepartmentResponse.model_validate(item)
        for item in admin_department_service.list_departments(
            limit=pagination.limit,
            offset=pagination.offset,
        )
    ]


@router.post(
    "/departments",
    response_model=AdminDepartmentResponse,
    status_code=status.HTTP_201_CREATED,
)
def create_admin_department(
    payload: AdminDepartmentCreateRequest,
    auth_user: AuthenticatedUser = Depends(get_current_admin_user),
    admin_department_service: AdminDepartmentService = Depends(
        get_admin_department_service
    ),
) -> AdminDepartmentResponse:
    department = admin_department_service.create_department(payload)
    return AdminDepartmentResponse.model_validate(department)


@router.patch("/departments/{department_id}", response_model=AdminDepartmentResponse)
def update_admin_department(
    department_id: str,
    payload: AdminDepartmentUpdateRequest,
    auth_user: AuthenticatedUser = Depends(get_current_admin_user),
    admin_department_service: AdminDepartmentService = Depends(
        get_admin_department_service
    ),
) -> AdminDepartmentResponse:
    department = admin_department_service.update_department(department_id, payload)
    return AdminDepartmentResponse.model_validate(department)


@router.delete("/departments/{department_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_admin_department(
    department_id: str,
    auth_user: AuthenticatedUser = Depends(get_current_admin_user),
    admin_department_service: AdminDepartmentService = Depends(
        get_admin_department_service
    ),
) -> Response:
    admin_department_service.delete_department(department_id)
    return Response(status_code=status.HTTP_204_NO_CONTENT)


@router.get("/doctors", response_model=list[AdminDoctorResponse])
def list_admin_doctors(
    pagination: PaginationParams = Depends(get_pagination_params),
    auth_user: AuthenticatedUser = Depends(get_current_admin_user),
    admin_doctor_service: AdminDoctorService = Depends(get_admin_doctor_service),
) -> list[AdminDoctorResponse]:
    return [
        AdminDoctorResponse.model_validate(item)
        for item in admin_doctor_service.list_doctors(
            limit=pagination.limit,
            offset=pagination.offset,
        )
    ]


@router.get("/users", response_model=list[AdminUserResponse])
def list_admin_users(
    role: str | None = None,
    status_filter: str | None = None,
    query: str | None = None,
    pagination: PaginationParams = Depends(get_pagination_params),
    auth_user: AuthenticatedUser = Depends(get_current_admin_user),
    admin_user_service: AdminUserService = Depends(get_admin_user_service),
) -> list[AdminUserResponse]:
    return [
        AdminUserResponse.model_validate(item)
        for item in admin_user_service.list_users(
            role=role,
            status_filter=status_filter,
            query=query,
            limit=pagination.limit,
            offset=pagination.offset,
        )
    ]


@router.patch("/users/{user_id}", response_model=AdminUserResponse)
def update_admin_user(
    user_id: str,
    payload: AdminUserUpdateRequest,
    auth_user: AuthenticatedUser = Depends(get_current_admin_user),
    admin_user_service: AdminUserService = Depends(get_admin_user_service),
) -> AdminUserResponse:
    return AdminUserResponse.model_validate(
        admin_user_service.update_user(
            user_id,
            payload,
            acting_admin_uid=auth_user.uid,
        )
    )


@router.get("/users/search", response_model=list[AdminDoctorUserLookupResponse])
def search_admin_users_by_email(
    email: str,
    exclude_doctor_id: str | None = None,
    auth_user: AuthenticatedUser = Depends(get_current_admin_user),
    admin_doctor_service: AdminDoctorService = Depends(get_admin_doctor_service),
) -> list[AdminDoctorUserLookupResponse]:
    return [
        AdminDoctorUserLookupResponse.model_validate(item)
        for item in admin_doctor_service.search_linkable_users_by_email(
            email,
            exclude_doctor_id=exclude_doctor_id,
        )
    ]


@router.post(
    "/doctors",
    response_model=AdminDoctorResponse,
    status_code=status.HTTP_201_CREATED,
)
def create_admin_doctor(
    payload: AdminDoctorCreateRequest,
    auth_user: AuthenticatedUser = Depends(get_current_admin_user),
    admin_doctor_service: AdminDoctorService = Depends(get_admin_doctor_service),
) -> AdminDoctorResponse:
    doctor = admin_doctor_service.create_doctor(payload)
    return AdminDoctorResponse.model_validate(doctor)


@router.patch("/doctors/{doctor_id}", response_model=AdminDoctorResponse)
def update_admin_doctor(
    doctor_id: str,
    payload: AdminDoctorUpdateRequest,
    auth_user: AuthenticatedUser = Depends(get_current_admin_user),
    admin_doctor_service: AdminDoctorService = Depends(get_admin_doctor_service),
) -> AdminDoctorResponse:
    doctor = admin_doctor_service.update_doctor(doctor_id, payload)
    return AdminDoctorResponse.model_validate(doctor)


@router.get("/availability-slots", response_model=list[AdminAvailabilitySlotListResponse])
def list_admin_availability_slots(
    department_id: str | None = None,
    doctor_id: str | None = None,
    date: str | None = None,
    pagination: PaginationParams = Depends(get_pagination_params),
    auth_user: AuthenticatedUser = Depends(get_current_admin_user),
    admin_slot_service: AdminAvailabilitySlotService = Depends(
        get_admin_availability_slot_service
    ),
) -> list[AdminAvailabilitySlotListResponse]:
    return [
        AdminAvailabilitySlotListResponse.model_validate(_admin_slot_list_item(item))
        for item in admin_slot_service.list_slots(
            department_id=department_id,
            doctor_id=doctor_id,
            slot_date=date,
            limit=pagination.limit,
            offset=pagination.offset,
        )
    ]


@router.post(
    "/availability-slots",
    response_model=AdminAvailabilitySlotResponse,
    status_code=status.HTTP_201_CREATED,
)
def create_admin_availability_slot(
    payload: AdminAvailabilitySlotCreateRequest,
    auth_user: AuthenticatedUser = Depends(get_current_admin_user),
    admin_slot_service: AdminAvailabilitySlotService = Depends(
        get_admin_availability_slot_service
    ),
) -> AdminAvailabilitySlotResponse:
    slot = admin_slot_service.create_slot(payload)
    return AdminAvailabilitySlotResponse.model_validate(slot)


@router.post(
    "/availability-slots/bulk",
    response_model=list[AdminAvailabilitySlotResponse],
    status_code=status.HTTP_201_CREATED,
)
def bulk_create_admin_availability_slots(
    payload: AdminAvailabilitySlotBulkCreateRequest,
    auth_user: AuthenticatedUser = Depends(get_current_admin_user),
    admin_slot_service: AdminAvailabilitySlotService = Depends(
        get_admin_availability_slot_service
    ),
) -> list[AdminAvailabilitySlotResponse]:
    return [
        AdminAvailabilitySlotResponse.model_validate(item)
        for item in admin_slot_service.bulk_create_slots(payload)
    ]


@router.patch(
    "/availability-slots/{slot_id}",
    response_model=AdminAvailabilitySlotResponse,
)
def update_admin_availability_slot(
    slot_id: str,
    payload: AdminAvailabilitySlotUpdateRequest,
    auth_user: AuthenticatedUser = Depends(get_current_admin_user),
    admin_slot_service: AdminAvailabilitySlotService = Depends(
        get_admin_availability_slot_service
    ),
) -> AdminAvailabilitySlotResponse:
    slot = admin_slot_service.update_slot(slot_id, payload)
    return AdminAvailabilitySlotResponse.model_validate(slot)


@router.post(
    "/maintenance/cleanup-expired-slots",
    response_model=AdminExpiredSlotCleanupResponse,
)
def cleanup_expired_non_booked_slots(
    payload: AdminExpiredSlotCleanupRequest,
    auth_user: AuthenticatedUser = Depends(get_current_admin_user),
    cleanup_service: ExpiredSlotCleanupService = Depends(
        get_expired_slot_cleanup_service
    ),
) -> AdminExpiredSlotCleanupResponse:
    result = cleanup_service.cleanup_expired_non_booked_slots(
        grace_hours=payload.grace_hours,
        department_id=payload.department_id,
        doctor_id=payload.doctor_id,
        apply=True,
    )
    return AdminExpiredSlotCleanupResponse.model_validate(
        {
            "checked": result.checked,
            "matched": result.matched,
            "deleted": result.deleted,
            "graceHours": payload.grace_hours,
            "applied": True,
        }
    )


@router.get("/appointments", response_model=list[AdminAppointmentListResponse])
def list_admin_appointments(
    department_id: str | None = None,
    doctor_id: str | None = None,
    date: str | None = None,
    status_filter: str | None = None,
    pagination: PaginationParams = Depends(get_pagination_params),
    auth_user: AuthenticatedUser = Depends(get_current_admin_user),
    admin_appointment_service: AdminAppointmentService = Depends(
        get_admin_appointment_service
    ),
) -> list[AdminAppointmentListResponse]:
    return [
        AdminAppointmentListResponse.model_validate(
            _admin_appointment_list_item(item)
        )
        for item in admin_appointment_service.list_appointments(
            department_id=department_id,
            doctor_id=doctor_id,
            appointment_date=date,
            status=status_filter,
            limit=pagination.limit,
            offset=pagination.offset,
        )
    ]


@router.get("/hospital-info", response_model=AdminHospitalInfoResponse)
def get_admin_hospital_info(
    auth_user: AuthenticatedUser = Depends(get_current_admin_user),
    admin_content_service: AdminContentService = Depends(get_admin_content_service),
) -> AdminHospitalInfoResponse:
    return AdminHospitalInfoResponse.model_validate(
        admin_content_service.get_hospital_info()
    )


@router.put("/hospital-info", response_model=AdminHospitalInfoResponse)
def upsert_admin_hospital_info(
    payload: AdminHospitalInfoUpsertRequest,
    auth_user: AuthenticatedUser = Depends(get_current_admin_user),
    admin_content_service: AdminContentService = Depends(get_admin_content_service),
) -> AdminHospitalInfoResponse:
    return AdminHospitalInfoResponse.model_validate(
        admin_content_service.upsert_hospital_info(payload)
    )


@router.get("/faq", response_model=list[AdminFaqResponse])
def list_admin_faq_items(
    pagination: PaginationParams = Depends(get_pagination_params),
    auth_user: AuthenticatedUser = Depends(get_current_admin_user),
    admin_content_service: AdminContentService = Depends(get_admin_content_service),
) -> list[AdminFaqResponse]:
    return [
        AdminFaqResponse.model_validate(item)
        for item in admin_content_service.list_faq_items(
            limit=pagination.limit,
            offset=pagination.offset,
        )
    ]


@router.post("/faq", response_model=AdminFaqResponse, status_code=status.HTTP_201_CREATED)
def create_admin_faq_item(
    payload: AdminFaqCreateRequest,
    auth_user: AuthenticatedUser = Depends(get_current_admin_user),
    admin_content_service: AdminContentService = Depends(get_admin_content_service),
) -> AdminFaqResponse:
    return AdminFaqResponse.model_validate(
        admin_content_service.create_faq_item(payload)
    )


@router.patch("/faq/{faq_id}", response_model=AdminFaqResponse)
def update_admin_faq_item(
    faq_id: str,
    payload: AdminFaqUpdateRequest,
    auth_user: AuthenticatedUser = Depends(get_current_admin_user),
    admin_content_service: AdminContentService = Depends(get_admin_content_service),
) -> AdminFaqResponse:
    return AdminFaqResponse.model_validate(
        admin_content_service.update_faq_item(faq_id, payload)
    )
