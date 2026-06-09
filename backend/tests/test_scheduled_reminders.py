from __future__ import annotations

from datetime import datetime, timedelta, timezone

from app.services.scheduled_reminder_service import ScheduledReminderService


class _ReminderRepo:
    def __init__(self) -> None:
        self.items: dict[str, dict] = {}

    def list_due_for_delivery(self, *, now=None) -> list[dict]:
        current_time = now or datetime.now(timezone.utc)
        due: list[dict] = []

        for reminder in self.items.values():
            if reminder.get("type") != "appointment_reminder":
                continue
            if reminder.get("status") != "pending":
                continue
            if reminder.get("deliveryStatus") == "sent":
                continue
            remind_at = datetime.fromisoformat(str(reminder.get("remindAt")))
            if remind_at <= current_time:
                due.append(dict(reminder))

        return due

    def update(self, reminder_id: str, data: dict) -> dict:
        self.items[reminder_id] = {
            **self.items[reminder_id],
            **data,
        }
        return self.items[reminder_id]


class _NotificationService:
    def __init__(self, *, success_count: int = 1) -> None:
        self.success_count = success_count
        self.sent: list[dict] = []

    def send_to_user(self, *, user_uid: str, title: str, body: str, data=None) -> int:
        self.sent.append(
            {
                "user_uid": user_uid,
                "title": title,
                "body": body,
                "data": data or {},
            }
        )
        return self.success_count


def test_send_due_reminders_marks_sent():
    repo = _ReminderRepo()
    notification_service = _NotificationService()
    service = ScheduledReminderService(
        reminder_repo=repo,
        notification_service=notification_service,
    )
    now = datetime.now(timezone.utc)
    repo.items["rem-1"] = {
        "id": "rem-1",
        "appointmentId": "appt-1",
        "patientUid": "patient-1",
        "title": "Upcoming appointment reminder",
        "message": "Your appointment starts soon.",
        "type": "appointment_reminder",
        "status": "pending",
        "deliveryStatus": "pending",
        "remindAt": (now - timedelta(minutes=5)).isoformat(),
    }

    result = service.send_due_reminders(now=now)

    assert result == {"checked": 1, "sent": 1, "skipped": 0}
    assert len(notification_service.sent) == 1
    assert repo.items["rem-1"]["deliveryStatus"] == "sent"
    assert repo.items["rem-1"]["sentAt"] == now.isoformat()


def test_send_due_reminders_skips_already_sent():
    repo = _ReminderRepo()
    notification_service = _NotificationService()
    service = ScheduledReminderService(
        reminder_repo=repo,
        notification_service=notification_service,
    )
    now = datetime.now(timezone.utc)
    repo.items["rem-1"] = {
        "id": "rem-1",
        "appointmentId": "appt-1",
        "patientUid": "patient-1",
        "title": "Upcoming appointment reminder",
        "message": "Your appointment starts soon.",
        "type": "appointment_reminder",
        "status": "pending",
        "deliveryStatus": "sent",
        "sentAt": (now - timedelta(minutes=1)).isoformat(),
        "remindAt": (now - timedelta(minutes=5)).isoformat(),
    }

    result = service.send_due_reminders(now=now)

    assert result == {"checked": 0, "sent": 0, "skipped": 0}
    assert notification_service.sent == []
