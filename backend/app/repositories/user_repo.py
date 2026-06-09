from __future__ import annotations

from datetime import datetime, timezone

from google.cloud.firestore import Client

from app.core.firebase import get_firestore_client
from app.core.pagination import paginate_list


class UserRepository:
    collection_name = "users"

    def __init__(self, client: Client | None = None) -> None:
        self.client = client or get_firestore_client()

    def get_by_id(self, uid: str) -> dict | None:
        snapshot = self.client.collection(self.collection_name).document(uid).get()
        if not snapshot.exists:
            return None
        payload = snapshot.to_dict()
        payload["uid"] = snapshot.id
        return payload

    def upsert(self, uid: str, data: dict) -> dict:
        now = datetime.now(timezone.utc)
        doc_ref = self.client.collection(self.collection_name).document(uid)
        existing = doc_ref.get()

        payload = {
            **data,
            "updatedAt": now,
        }
        if not existing.exists:
            payload["createdAt"] = now

        doc_ref.set(payload, merge=True)
        fresh = doc_ref.get().to_dict() or {}
        fresh["uid"] = uid
        return fresh

    def search_by_email_prefix(self, query: str, limit: int = 5) -> list[dict]:
        normalized = query.strip().lower()
        if not normalized:
            return []

        snapshots = (
            self.client.collection(self.collection_name)
            .order_by("email")
            .start_at([normalized])
            .end_at([f"{normalized}\uf8ff"])
            .limit(limit)
            .stream()
        )

        results: list[dict] = []
        for snapshot in snapshots:
            payload = snapshot.to_dict() or {}
            payload["uid"] = snapshot.id
            results.append(payload)
        return results

    def list_by_ids(self, user_ids: list[str]) -> dict[str, dict]:
        normalized = [user_id for user_id in dict.fromkeys(user_ids) if user_id]
        if not normalized:
            return {}

        items: dict[str, dict] = {}
        document_refs = [
            self.client.collection(self.collection_name).document(user_id)
            for user_id in normalized
        ]

        for snapshot in self.client.get_all(document_refs):
            if not snapshot.exists:
                continue
            payload = snapshot.to_dict() or {}
            payload["uid"] = snapshot.id
            items[snapshot.id] = payload

        return items

    def list_all(
        self,
        *,
        role: str | None = None,
        status: str | None = None,
        query: str | None = None,
        limit: int | None = None,
        offset: int = 0,
    ) -> list[dict]:
        normalized_query = (query or "").strip().lower()
        items: list[dict] = []
        firestore_query = self.client.collection(self.collection_name)
        if role:
            firestore_query = firestore_query.where("role", "==", role)
        if status:
            firestore_query = firestore_query.where("status", "==", status)

        for snapshot in firestore_query.stream():
            payload = snapshot.to_dict() or {}
            payload["uid"] = snapshot.id

            if normalized_query:
                full_name = str(payload.get("fullName", "")).lower()
                email = str(payload.get("email", "")).lower()
                phone = str(payload.get("phone", "")).lower()
                if (
                    normalized_query not in full_name
                    and normalized_query not in email
                    and normalized_query not in phone
                ):
                    continue

            items.append(payload)

        items = sorted(
            items,
            key=lambda item: (
                str(item.get("fullName") or item.get("email") or "").lower(),
                str(item.get("email") or "").lower(),
            ),
        )
        if limit is None:
            return items
        return paginate_list(items, limit=limit, offset=offset)
