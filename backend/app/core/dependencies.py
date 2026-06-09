from __future__ import annotations

from dataclasses import dataclass
from functools import lru_cache

from fastapi import Depends, HTTPException, status
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer

from app.core.security import AuthenticatedUser, decode_bearer_token
from app.repositories.appointment_repo import AppointmentRepository
from app.repositories.availability_slot_repo import AvailabilitySlotRepository
from app.repositories.department_repo import DepartmentRepository
from app.repositories.device_token_repo import DeviceTokenRepository
from app.repositories.faq_repo import FaqRepository
from app.repositories.hospital_info_repo import HospitalInfoRepository
from app.repositories.patient_repo import PatientRepository
from app.repositories.reminder_repo import ReminderRepository
from app.repositories.doctor_repo import DoctorRepository
from app.repositories.user_repo import UserRepository
from app.services.admin_content_service import AdminContentService
from app.services.admin_department_service import AdminDepartmentService
from app.services.admin_doctor_service import AdminDoctorService
from app.services.admin_availability_slot_service import AdminAvailabilitySlotService
from app.services.admin_appointment_service import AdminAppointmentService
from app.services.admin_user_service import AdminUserService
from app.services.auth_service import AuthService
from app.services.booking_service import BookingService
from app.services.content_service import ContentService
from app.services.doctor_portal_service import DoctorPortalService
from app.services.expired_slot_cleanup_service import ExpiredSlotCleanupService
from app.services.notification_service import NotificationService
from app.services.reminder_service import ReminderService


bearer_scheme = HTTPBearer(auto_error=True)


@dataclass(frozen=True)
class DoctorAccessContext:
    auth_user: AuthenticatedUser
    user_record: dict
    doctor_record: dict


def get_current_auth_user(
    credentials: HTTPAuthorizationCredentials = Depends(bearer_scheme),
) -> AuthenticatedUser:
    return decode_bearer_token(credentials.credentials)


@lru_cache
def get_user_repository() -> UserRepository:
    return UserRepository()


@lru_cache
def get_patient_repository() -> PatientRepository:
    return PatientRepository()


@lru_cache
def get_doctor_repository() -> DoctorRepository:
    return DoctorRepository()


@lru_cache
def get_device_token_repository() -> DeviceTokenRepository:
    return DeviceTokenRepository()


def get_current_admin_user(
    auth_user: AuthenticatedUser = Depends(get_current_auth_user),
    user_repo: UserRepository = Depends(get_user_repository),
) -> AuthenticatedUser:
    user_record = user_repo.get_by_id(auth_user.uid)
    if not user_record:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="You do not have admin access to this resource.",
        )

    if user_record.get("role") != "admin":
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="You do not have admin access to this resource.",
        )

    return auth_user


def get_current_doctor_user(
    auth_user: AuthenticatedUser = Depends(get_current_auth_user),
    user_repo: UserRepository = Depends(get_user_repository),
    doctor_repo: DoctorRepository = Depends(get_doctor_repository),
) -> DoctorAccessContext:
    user_record = user_repo.get_by_id(auth_user.uid)
    if not user_record or user_record.get("role") != "doctor":
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="You do not have doctor access to this resource.",
        )

    if user_record.get("status") != "active":
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="This doctor account is not active.",
        )

    doctor_record = doctor_repo.get_by_user_id(auth_user.uid)
    if not doctor_record:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="This doctor account is not linked to a doctor profile yet.",
        )

    if not doctor_record.get("isActive", False):
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="This doctor profile is inactive.",
        )

    return DoctorAccessContext(
        auth_user=auth_user,
        user_record=user_record,
        doctor_record=doctor_record,
    )


@lru_cache
def get_auth_service() -> AuthService:
    return AuthService(
        user_repo=get_user_repository(),
        patient_repo=get_patient_repository(),
        device_token_repo=get_device_token_repository(),
    )


@lru_cache
def get_notification_service() -> NotificationService:
    return NotificationService(
        device_token_repo=get_device_token_repository(),
    )


@lru_cache
def get_booking_service() -> BookingService:
    return BookingService(
        department_repo=DepartmentRepository(),
        doctor_repo=get_doctor_repository(),
        slot_repo=AvailabilitySlotRepository(),
        appointment_repo=AppointmentRepository(),
        user_repo=get_user_repository(),
        patient_repo=get_patient_repository(),
        reminder_repo=ReminderRepository(),
        notification_service=get_notification_service(),
    )


@lru_cache
def get_admin_department_service() -> AdminDepartmentService:
    return AdminDepartmentService(
        department_repo=DepartmentRepository(),
        doctor_repo=get_doctor_repository(),
        slot_repo=AvailabilitySlotRepository(),
        appointment_repo=AppointmentRepository(),
    )


@lru_cache
def get_admin_doctor_service() -> AdminDoctorService:
    return AdminDoctorService(
        doctor_repo=get_doctor_repository(),
        department_repo=DepartmentRepository(),
        appointment_repo=AppointmentRepository(),
        user_repo=get_user_repository(),
    )


@lru_cache
def get_admin_availability_slot_service() -> AdminAvailabilitySlotService:
    return AdminAvailabilitySlotService(
        slot_repo=AvailabilitySlotRepository(),
        department_repo=DepartmentRepository(),
        doctor_repo=get_doctor_repository(),
    )


@lru_cache
def get_admin_appointment_service() -> AdminAppointmentService:
    return AdminAppointmentService(
        appointment_repo=AppointmentRepository(),
    )


@lru_cache
def get_admin_user_service() -> AdminUserService:
    return AdminUserService(
        user_repo=get_user_repository(),
    )


@lru_cache
def get_expired_slot_cleanup_service() -> ExpiredSlotCleanupService:
    return ExpiredSlotCleanupService(
        slot_repo=AvailabilitySlotRepository(),
    )


@lru_cache
def get_content_service() -> ContentService:
    return ContentService(
        hospital_info_repo=HospitalInfoRepository(),
        faq_repo=FaqRepository(),
    )


@lru_cache
def get_admin_content_service() -> AdminContentService:
    return AdminContentService(
        hospital_info_repo=HospitalInfoRepository(),
        faq_repo=FaqRepository(),
    )


@lru_cache
def get_reminder_service() -> ReminderService:
    return ReminderService(
        reminder_repo=ReminderRepository(),
        patient_repo=get_patient_repository(),
        user_repo=get_user_repository(),
        appointment_repo=AppointmentRepository(),
        doctor_repo=get_doctor_repository(),
    )


@lru_cache
def get_doctor_portal_service() -> DoctorPortalService:
    return DoctorPortalService(
        appointment_repo=AppointmentRepository(),
        slot_repo=AvailabilitySlotRepository(),
        department_repo=DepartmentRepository(),
        user_repo=get_user_repository(),
        patient_repo=get_patient_repository(),
    )
