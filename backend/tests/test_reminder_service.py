from __future__ import annotations

from app.services.reminder_service import ReminderService


class FakeReminderRepo:
    def __init__(self, *, patient_items: list[dict], doctor_items: list[dict]) -> None:
        self._patient_items = patient_items
        self._doctor_items = doctor_items

    def list_for_patient(self, uid: str, *, limit: int = 200, offset: int = 0) -> list[dict]:
        return list(self._patient_items)

    def list_for_doctor(
        self,
        doctor_user_uid: str,
        *,
        limit: int = 200,
        offset: int = 0,
    ) -> list[dict]:
        return list(self._doctor_items)

    @staticmethod
    def _parse_datetime(value: object):
        from datetime import datetime, timezone

        if not isinstance(value, str) or not value.strip():
            return None

        try:
            parsed = datetime.fromisoformat(value)
        except ValueError:
            return None

        if parsed.tzinfo is None:
            return parsed.replace(tzinfo=timezone.utc)
        return parsed


def test_list_patient_reminders_filters_out_past_appointments():
    repo = FakeReminderRepo(
        patient_items=[
            {
                "id": "past-reminder",
                "appointmentDate": "2020-01-01",
                "startTime": "09:00",
                "remindAt": "2019-12-31T08:00:00+00:00",
                "status": "pending",
            },
            {
                "id": "future-reminder",
                "appointmentDate": "2099-01-01",
                "startTime": "09:00",
                "remindAt": "2098-12-31T08:00:00+00:00",
                "status": "pending",
            },
        ],
        doctor_items=[],
    )
    service = ReminderService(reminder_repo=repo)

    result = service.list_patient_reminders("patient-1")

    assert [item["id"] for item in result] == ["future-reminder"]


def test_list_doctor_alerts_filters_out_past_appointments():
    repo = FakeReminderRepo(
        patient_items=[],
        doctor_items=[
            {
                "id": "past-alert",
                "appointmentDate": "2020-01-01",
                "startTime": "09:00",
                "remindAt": "2019-12-31T08:00:00+00:00",
                "status": "pending",
            },
            {
                "id": "future-alert",
                "appointmentDate": "2099-01-01",
                "startTime": "09:30",
                "remindAt": "2098-12-31T08:00:00+00:00",
                "status": "read",
            },
        ],
    )
    service = ReminderService(reminder_repo=repo)

    result = service.list_doctor_alerts("doctor-1")

    assert [item["id"] for item in result] == ["future-alert"]
