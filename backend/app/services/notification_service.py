from __future__ import annotations

import logging
from time import sleep

from firebase_admin import messaging

from app.core.config import get_settings
from app.core.firebase import send_multicast_notification
from app.repositories.device_token_repo import DeviceTokenRepository


logger = logging.getLogger(__name__)


class NotificationService:
    def __init__(self, device_token_repo: DeviceTokenRepository) -> None:
        self.device_token_repo = device_token_repo
        self.settings = get_settings()

    def send_to_user(
        self,
        *,
        user_uid: str,
        title: str,
        body: str,
        data: dict[str, str] | None = None,
    ) -> int:
        tokens = self.device_token_repo.list_active_tokens_for_user(user_uid)
        if not tokens:
            return 0

        try:
            result = self._send_with_retry(
                tokens=tokens,
                title=title,
                body=body,
                data=data,
            )
        except Exception as exc:
            logger.warning(
                "Notification delivery failed for user %s with event %s: %s",
                user_uid,
                (data or {}).get("event"),
                exc,
            )
            return 0

        if result is None:
            return 0

        invalid_tokens: list[str] = []
        for index, response in enumerate(result.responses):
            if response.success:
                continue
            exception = response.exception
            if isinstance(exception, messaging.UnregisteredError):
                invalid_tokens.append(tokens[index])

        for token in invalid_tokens:
            self.device_token_repo.deactivate(token)

        return result.success_count

    def _send_with_retry(
        self,
        *,
        tokens: list[str],
        title: str,
        body: str,
        data: dict[str, str] | None = None,
    ):
        attempts = max(1, self.settings.notification_retry_attempts)
        base_delay = max(0.05, self.settings.notification_retry_base_delay_seconds)

        last_error: Exception | None = None
        for attempt in range(1, attempts + 1):
            try:
                return send_multicast_notification(
                    tokens=tokens,
                    title=title,
                    body=body,
                    data=data,
                )
            except Exception as exc:
                last_error = exc
                if attempt >= attempts:
                    break
                sleep(base_delay * (2 ** (attempt - 1)))

        if last_error is not None:
            raise last_error
        return None
