from __future__ import annotations

from fastapi import APIRouter, Depends

from app.core.dependencies import get_current_auth_user, get_reminder_service
from app.core.pagination import PaginationParams, get_pagination_params
from app.core.security import AuthenticatedUser
from app.schemas.reminder import (
    ReminderListResponse,
    ReminderResponse,
    ReminderUpdateRequest,
)
from app.services.reminder_service import ReminderService


router = APIRouter()


def _patient_reminder_list_item(reminder: dict) -> dict:
    return {
        "id": reminder.get("id"),
        "patientName": reminder.get("patientName"),
        "departmentName": reminder.get("departmentName"),
        "doctorName": reminder.get("doctorName"),
        "doctorGender": reminder.get("doctorGender"),
        "appointmentDate": reminder.get("appointmentDate"),
        "startTime": reminder.get("startTime"),
        "remindAt": reminder.get("remindAt"),
        "title": reminder.get("title"),
        "message": reminder.get("message"),
        "type": reminder.get("type"),
        "status": reminder.get("status"),
    }


@router.get("/reminders/me", response_model=list[ReminderListResponse])
def list_my_reminders(
    pagination: PaginationParams = Depends(get_pagination_params),
    auth_user: AuthenticatedUser = Depends(get_current_auth_user),
    reminder_service: ReminderService = Depends(get_reminder_service),
) -> list[ReminderListResponse]:
    return [
        ReminderListResponse.model_validate(_patient_reminder_list_item(item))
        for item in reminder_service.list_patient_reminders(
            auth_user.uid,
            limit=pagination.limit,
            offset=pagination.offset,
        )
    ]


@router.patch("/reminders/{reminder_id}", response_model=ReminderResponse)
def update_my_reminder(
    reminder_id: str,
    payload: ReminderUpdateRequest,
    auth_user: AuthenticatedUser = Depends(get_current_auth_user),
    reminder_service: ReminderService = Depends(get_reminder_service),
) -> ReminderResponse:
    return ReminderResponse.model_validate(
        reminder_service.update_reminder(
            auth_user=auth_user,
            reminder_id=reminder_id,
            payload=payload,
        )
    )
