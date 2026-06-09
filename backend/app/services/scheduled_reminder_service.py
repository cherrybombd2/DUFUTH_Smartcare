from __future__ import annotations

from datetime import datetime, timezone

from app.repositories.reminder_repo import ReminderRepository
from app.services.notification_service import NotificationService


class ScheduledReminderService:
    def __init__(
        self,
        *,
        reminder_repo: ReminderRepository,
        notification_service: NotificationService,
    ) -> None:
        self.reminder_repo = reminder_repo
        self.notification_service = notification_service

    def send_due_reminders(self, *, now: datetime | None = None) -> dict[str, int]:
        current_time = now or datetime.now(timezone.utc)
        reminders = self.reminder_repo.list_due_for_delivery(now=current_time)

        sent = 0
        skipped = 0

        for reminder in reminders:
            patient_uid = str(reminder.get("patientUid", "")).strip()
            if not patient_uid:
                skipped += 1
                continue

            success_count = self.notification_service.send_to_user(
                user_uid=patient_uid,
                title=str(reminder.get("title", "Appointment reminder")),
                body=str(reminder.get("message", "")),
                data={
                    "event": "appointment_reminder_due",
                    "appointmentId": str(reminder.get("appointmentId", "")),
                    "reminderId": str(reminder.get("id", "")),
                },
            )

            if success_count > 0:
                sent += 1
                self.reminder_repo.update(
                    str(reminder.get("id", "")),
                    {
                        "deliveryStatus": "sent",
                        "sentAt": current_time.isoformat(),
                    },
                )
            else:
                skipped += 1

        return {
            "checked": len(reminders),
            "sent": sent,
            "skipped": skipped,
        }
