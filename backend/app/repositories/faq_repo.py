from __future__ import annotations

from datetime import datetime, timezone

from google.cloud.firestore import Client

from app.core.firebase import get_firestore_client
from app.core.pagination import paginate_list


class FaqRepository:
    collection_name = "faq_items"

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
        items = sorted(
            items,
            key=lambda item: (
                int(item.get("sortOrder", 0)),
                str(item.get("question", "")).lower(),
            ),
        )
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
        items = sorted(
            items,
            key=lambda item: (
                int(item.get("sortOrder", 0)),
                str(item.get("question", "")).lower(),
            ),
        )
        if limit is None:
            return items
        return paginate_list(items, limit=limit, offset=offset)

    def get_by_id(self, faq_id: str) -> dict | None:
        snapshot = self.client.collection(self.collection_name).document(faq_id).get()
        if not snapshot.exists:
            return None
        payload = snapshot.to_dict() or {}
        payload["id"] = snapshot.id
        return payload

    def create(self, faq_id: str, data: dict) -> dict:
        now = datetime.now(timezone.utc)
        doc_ref = self.client.collection(self.collection_name).document(faq_id)
        doc_ref.set(
            {
                **data,
                "createdAt": now,
                "updatedAt": now,
            }
        )
        fresh = doc_ref.get().to_dict() or {}
        fresh["id"] = faq_id
        return fresh

    def update(self, faq_id: str, data: dict) -> dict:
        doc_ref = self.client.collection(self.collection_name).document(faq_id)
        doc_ref.set(
            {
                **data,
                "updatedAt": datetime.now(timezone.utc),
            },
            merge=True,
        )
        fresh = doc_ref.get().to_dict() or {}
        fresh["id"] = faq_id
        return fresh
