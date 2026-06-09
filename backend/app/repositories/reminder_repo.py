from __future__ import annotations

from datetime import datetime, timezone

from google.cloud.firestore import Client

from app.core.firebase import get_firestore_client
from app.core.pagination import paginate_list


class ReminderRepository:
    collection_name = "reminders"

    def __init__(self, client: Client | None = None) -> None:
        self.client = client or get_firestore_client()

    def get_by_id(self, reminder_id: str) -> dict | None:
        snapshot = self.client.collection(self.collection_name).document(reminder_id).get()
        if not snapshot.exists:
            return None
        payload = snapshot.to_dict() or {}
        payload["id"] = snapshot.id
        return payload

    def upsert(self, reminder_id: str, data: dict) -> dict:
        now = datetime.now(timezone.utc)
        doc_ref = self.client.collection(self.collection_name).document(reminder_id)
        existing = doc_ref.get()
        doc_ref.set(
            {
                **data,
                "updatedAt": now,
                **({} if existing.exists else {"createdAt": now}),
            },
            merge=True,
        )
        fresh = doc_ref.get().to_dict() or {}
        fresh["id"] = reminder_id
        return fresh

    def update(self, reminder_id: str, data: dict) -> dict:
        return self.upsert(reminder_id, data)

    def list_due_for_delivery(
        self,
        *,
        now: datetime | None = None,
        limit: int | None = None,
        offset: int = 0,
    ) -> list[dict]:
        current_time = now or datetime.now(timezone.utc)
        current_time_iso = current_time.isoformat()
        items: list[dict] = []

        query = (
            self.client.collection(self.collection_name)
            .where("type", "==", "appointment_reminder")
            .where("status", "==", "pending")
            .where("remindAt", "<=", current_time_iso)
        )

        for snapshot in query.stream():
            payload = snapshot.to_dict() or {}
            if payload.get("deliveryStatus") == "sent":
                continue

            payload["id"] = snapshot.id
            items.append(payload)

        items = sorted(
            items,
            key=lambda item: (
                str(item.get("remindAt", "")),
                str(item.get("appointmentDate", "")),
                str(item.get("startTime", "")),
            ),
        )
        if limit is None:
            return items
        return paginate_list(items, limit=limit, offset=offset)

    def list_for_patient(
        self,
        patient_uid: str,
        *,
        include_cancelled: bool = False,
        limit: int | None = None,
        offset: int = 0,
    ) -> list[dict]:
        query = self.client.collection(self.collection_name).where("patientUid", "==", patient_uid)
        items: list[dict] = []
        for snapshot in query.stream():
            payload = snapshot.to_dict() or {}
            if not include_cancelled and payload.get("status") == "cancelled":
                continue
            payload["id"] = snapshot.id
            items.append(payload)

        items = sorted(
            items,
            key=lambda item: (
                1 if str(item.get("status", "")).lower() == "dismissed" else 0,
                str(item.get("remindAt", "")),
                str(item.get("appointmentDate", "")),
                str(item.get("startTime", "")),
            ),
        )
        if limit is None:
            return items
        return paginate_list(items, limit=limit, offset=offset)

    def list_for_doctor(
        self,
        doctor_user_uid: str,
        *,
        limit: int | None = None,
        offset: int = 0,
    ) -> list[dict]:
        query = self.client.collection(self.collection_name).where(
            "doctorUserUid",
            "==",
            doctor_user_uid,
        )
        items: list[dict] = []
        for snapshot in query.stream():
            payload = snapshot.to_dict() or {}
            if payload.get("status") == "dismissed":
                # keep dismissed items visible lower in the list so doctors can still review them
                pass
            payload["id"] = snapshot.id
            items.append(payload)

        items = sorted(
            items,
            key=lambda item: (
                1 if str(item.get("status", "")).lower() == "dismissed" else 0,
                str(item.get("remindAt", "")),
            ),
            reverse=True,
        )
        if limit is None:
            return items
        return paginate_list(items, limit=limit, offset=offset)

    @staticmethod
    def _parse_datetime(value: object) -> datetime | None:
        if not isinstance(value, str) or not value.strip():
            return None

        try:
            parsed = datetime.fromisoformat(value)
        except ValueError:
            return None

        if parsed.tzinfo is None:
            return parsed.replace(tzinfo=timezone.utc)
        return parsed
