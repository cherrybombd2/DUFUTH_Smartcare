from __future__ import annotations

from datetime import datetime, timezone

from google.cloud.firestore import Client

from app.core.firebase import get_firestore_client


class HospitalInfoRepository:
    collection_name = "app_content"
    document_id = "hospital_info"

    def __init__(self, client: Client | None = None) -> None:
        self.client = client or get_firestore_client()

    def get(self) -> dict | None:
        snapshot = (
            self.client.collection(self.collection_name).document(self.document_id).get()
        )
        if not snapshot.exists:
            return None
        payload = snapshot.to_dict() or {}
        payload["id"] = snapshot.id
        return payload

    def upsert(self, data: dict) -> dict:
        now = datetime.now(timezone.utc)
        doc_ref = self.client.collection(self.collection_name).document(self.document_id)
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
        fresh["id"] = self.document_id
        return fresh
