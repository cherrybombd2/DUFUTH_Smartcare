from __future__ import annotations

from pathlib import Path
import sys

sys.path.append(str(Path(__file__).resolve().parents[1]))

from app.repositories.device_token_repo import DeviceTokenRepository
from app.repositories.reminder_repo import ReminderRepository
from app.services.notification_service import NotificationService
from app.services.scheduled_reminder_service import ScheduledReminderService


def main() -> None:
    service = ScheduledReminderService(
        reminder_repo=ReminderRepository(),
        notification_service=NotificationService(
            device_token_repo=DeviceTokenRepository(),
        ),
    )
    result = service.send_due_reminders()
    print(
        "Due reminder run complete. "
        f"Checked {result['checked']}, sent {result['sent']}, skipped {result['skipped']}."
    )


if __name__ == "__main__":
    main()
