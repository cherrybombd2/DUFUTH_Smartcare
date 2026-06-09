from __future__ import annotations

from datetime import datetime, timezone

from google.cloud.firestore import Client

from app.core.firebase import get_firestore_client
from app.core.pagination import paginate_list


class DepartmentRepository:
    collection_name = "departments"

    def __init__(self, client: Client | None = None) -> None:
        self.client = client or get_firestore_client()

    def list_active(
        self,
        *,
        limit: int | None = None,
        offset: int = 0,
    ) -> list[dict]:
        query = self.client.collection(self.collection_name).where("isActive", "==", True)
        items: list[dict] = []
        for snapshot in query.stream():
            payload = snapshot.to_dict() or {}
            payload["id"] = snapshot.id
            items.append(payload)
        items = sorted(items, key=lambda item: str(item.get("name", "")).lower())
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
        items = sorted(items, key=lambda item: str(item.get("name", "")).lower())
        if limit is None:
            return items
        return paginate_list(items, limit=limit, offset=offset)

    def get_by_id(self, department_id: str) -> dict | None:
        snapshot = (
            self.client.collection(self.collection_name).document(department_id).get()
        )
        if not snapshot.exists:
            return None
        payload = snapshot.to_dict() or {}
        payload["id"] = snapshot.id
        return payload

    def create(self, department_id: str, data: dict) -> dict:
        now = datetime.now(timezone.utc)
        doc_ref = self.client.collection(self.collection_name).document(department_id)
        doc_ref.set(
            {
                **data,
                "updatedAt": now,
                "createdAt": now,
            }
        )
        fresh = doc_ref.get().to_dict() or {}
        fresh["id"] = department_id
        return fresh

    def update(self, department_id: str, data: dict) -> dict:
        now = datetime.now(timezone.utc)
        doc_ref = self.client.collection(self.collection_name).document(department_id)
        doc_ref.set(
            {
                **data,
                "updatedAt": now,
            },
            merge=True,
        )
        fresh = doc_ref.get().to_dict() or {}
        fresh["id"] = department_id
        return fresh

    def delete(self, department_id: str) -> None:
        self.client.collection(self.collection_name).document(department_id).delete()
