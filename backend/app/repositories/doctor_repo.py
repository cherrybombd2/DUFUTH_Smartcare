from __future__ import annotations

from datetime import datetime, timezone

from google.cloud.firestore import Client

from app.core.firebase import get_firestore_client
from app.core.pagination import paginate_list


class DoctorRepository:
    collection_name = "doctor_profiles"

    def __init__(self, client: Client | None = None) -> None:
        self.client = client or get_firestore_client()

    def list_active(
        self,
        department_id: str | None = None,
        *,
        limit: int | None = None,
        offset: int = 0,
    ) -> list[dict]:
        query = self.client.collection(self.collection_name).where("isActive", "==", True)
        if department_id:
            query = query.where("departmentId", "==", department_id)

        items: list[dict] = []
        for snapshot in query.stream():
            payload = snapshot.to_dict() or {}
            payload["id"] = snapshot.id
            items.append(payload)
        items = sorted(items, key=lambda item: str(item.get("fullName", "")).lower())
        if limit is None:
            return items
        return paginate_list(items, limit=limit, offset=offset)

    def list_all(
        self,
        *,
        limit: int | None = None,
        offset: int = 0,
    ) -> list[dict]:
        items: list[dict] = []
        for snapshot in self.client.collection(self.collection_name).stream():
            payload = snapshot.to_dict() or {}
            payload["id"] = snapshot.id
            items.append(payload)
        items = sorted(items, key=lambda item: str(item.get("fullName", "")).lower())
        if limit is None:
            return items
        return paginate_list(items, limit=limit, offset=offset)

    def get_by_id(self, doctor_id: str) -> dict | None:
        snapshot = self.client.collection(self.collection_name).document(doctor_id).get()
        if not snapshot.exists:
            return None
        payload = snapshot.to_dict() or {}
        payload["id"] = snapshot.id
        return payload

    def get_by_user_id(self, user_id: str) -> dict | None:
        if not user_id:
            return None

        query = self.client.collection(self.collection_name).where("userId", "==", user_id).limit(1)
        for snapshot in query.stream():
            payload = snapshot.to_dict() or {}
            payload["id"] = snapshot.id
            return payload
        return None

    def list_by_user_ids(self, user_ids: list[str]) -> list[dict]:
        normalized = [user_id for user_id in dict.fromkeys(user_ids) if user_id]
        if not normalized:
            return []

        items: list[dict] = []
        for chunk_start in range(0, len(normalized), 10):
            chunk = normalized[chunk_start : chunk_start + 10]
            query = self.client.collection(self.collection_name).where("userId", "in", chunk)
            for snapshot in query.stream():
                payload = snapshot.to_dict() or {}
                payload["id"] = snapshot.id
                items.append(payload)
        return items

    def create(self, doctor_id: str, data: dict) -> dict:
        now = datetime.now(timezone.utc)
        doc_ref = self.client.collection(self.collection_name).document(doctor_id)
        doc_ref.set(
            {
                **data,
                "updatedAt": now,
                "createdAt": now,
            }
        )
        fresh = doc_ref.get().to_dict() or {}
        fresh["id"] = doctor_id
        return fresh

    def update(self, doctor_id: str, data: dict) -> dict:
        now = datetime.now(timezone.utc)
        doc_ref = self.client.collection(self.collection_name).document(doctor_id)
        doc_ref.set(
            {
                **data,
                "updatedAt": now,
            },
            merge=True,
        )
        fresh = doc_ref.get().to_dict() or {}
        fresh["id"] = doctor_id
        return fresh

    def has_any_for_department(self, department_id: str) -> bool:
        query = (
            self.client.collection(self.collection_name)
            .where("departmentId", "==", department_id)
            .limit(1)
        )
        for _ in query.stream():
            return True
        return False
