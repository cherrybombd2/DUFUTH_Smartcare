from __future__ import annotations

from datetime import datetime, timezone

from google.cloud.firestore import Client

from app.core.firebase import get_firestore_client
from app.core.pagination import paginate_list


class AvailabilitySlotRepository:
    collection_name = "availability_slots"

    def __init__(self, client: Client | None = None) -> None:
        self.client = client or get_firestore_client()

    def list_available(
        self,
        *,
        department_id: str | None = None,
        doctor_id: str | None = None,
        slot_date: str | None = None,
        limit: int | None = None,
        offset: int = 0,
    ) -> list[dict]:
        query = self.client.collection(self.collection_name).where("status", "==", "available")
        if department_id:
            query = query.where("departmentId", "==", department_id)
        if doctor_id:
            query = query.where("doctorId", "==", doctor_id)
        if slot_date:
            query = query.where("date", "==", slot_date)

        items: list[dict] = []
        for snapshot in query.stream():
            payload = snapshot.to_dict() or {}
            payload["id"] = snapshot.id
            items.append(payload)
        items = sorted(
            items,
            key=lambda item: (
                str(item.get("date", "")),
                str(item.get("startTime", "")),
            ),
        )
        if limit is None:
            return items
        return paginate_list(items, limit=limit, offset=offset)

    def list_all(
        self,
        *,
        department_id: str | None = None,
        doctor_id: str | None = None,
        slot_date: str | None = None,
        status: str | None = None,
        limit: int | None = None,
        offset: int = 0,
    ) -> list[dict]:
        query = self.client.collection(self.collection_name)
        if department_id:
            query = query.where("departmentId", "==", department_id)
        if doctor_id:
            query = query.where("doctorId", "==", doctor_id)
        if slot_date:
            query = query.where("date", "==", slot_date)
        if status:
            query = query.where("status", "==", status)

        items: list[dict] = []
        for snapshot in query.stream():
            payload = snapshot.to_dict() or {}
            payload["id"] = snapshot.id
            items.append(payload)
        items = sorted(
            items,
            key=lambda item: (
                str(item.get("date", "")),
                str(item.get("startTime", "")),
            ),
        )
        if limit is None:
            return items
        return paginate_list(items, limit=limit, offset=offset)

    def get_by_id(self, slot_id: str) -> dict | None:
        snapshot = self.client.collection(self.collection_name).document(slot_id).get()
        if not snapshot.exists:
            return None
        payload = snapshot.to_dict() or {}
        payload["id"] = snapshot.id
        return payload

    def create(self, slot_id: str, data: dict) -> dict:
        now = datetime.now(timezone.utc)
        doc_ref = self.client.collection(self.collection_name).document(slot_id)
        doc_ref.set(
            {
                **data,
                "updatedAt": now,
                "createdAt": now,
            }
        )
        fresh = doc_ref.get().to_dict() or {}
        fresh["id"] = slot_id
        return fresh

    def update(self, slot_id: str, data: dict) -> dict:
        now = datetime.now(timezone.utc)
        doc_ref = self.client.collection(self.collection_name).document(slot_id)
        doc_ref.set(
            {
                **data,
                "updatedAt": now,
            },
            merge=True,
        )
        fresh = doc_ref.get().to_dict() or {}
        fresh["id"] = slot_id
        return fresh

    def mark_booked(self, slot_id: str, *, patient_uid: str, appointment_id: str) -> dict:
        now = datetime.now(timezone.utc)
        doc_ref = self.client.collection(self.collection_name).document(slot_id)
        snapshot = doc_ref.get()
        if not snapshot.exists:
            raise ValueError("Availability slot not found.")

        payload = snapshot.to_dict() or {}
        if payload.get("status") != "available":
            raise ValueError("This time slot is no longer available.")

        doc_ref.set(
            {
                "status": "booked",
                "bookedBy": patient_uid,
                "appointmentId": appointment_id,
                "updatedAt": now,
            },
            merge=True,
        )

        fresh = doc_ref.get().to_dict() or {}
        fresh["id"] = slot_id
        return fresh

    def mark_available(self, slot_id: str) -> dict:
        now = datetime.now(timezone.utc)
        doc_ref = self.client.collection(self.collection_name).document(slot_id)
        snapshot = doc_ref.get()
        if not snapshot.exists:
            raise ValueError("Availability slot not found.")

        doc_ref.set(
            {
                "status": "available",
                "bookedBy": None,
                "appointmentId": None,
                "updatedAt": now,
            },
            merge=True,
        )

        fresh = doc_ref.get().to_dict() or {}
        fresh["id"] = slot_id
        return fresh

    def delete(self, slot_id: str) -> None:
        self.client.collection(self.collection_name).document(slot_id).delete()

    def has_any_for_department(self, department_id: str) -> bool:
        query = (
            self.client.collection(self.collection_name)
            .where("departmentId", "==", department_id)
            .limit(1)
        )
        for _ in query.stream():
            return True
        return False
