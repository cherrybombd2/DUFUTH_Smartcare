from __future__ import annotations

from datetime import datetime, timezone

from google.cloud.firestore import Client

from app.core.firebase import get_firestore_client


class PatientRepository:
    collection_name = "patient_profiles"

    def __init__(self, client: Client | None = None) -> None:
        self.client = client or get_firestore_client()

    def get_by_user_id(self, user_id: str) -> dict | None:
        snapshot = self.client.collection(self.collection_name).document(user_id).get()
        if not snapshot.exists:
            return None
        payload = snapshot.to_dict()
        payload["userId"] = snapshot.id
        return payload

    def upsert(self, user_id: str, data: dict) -> dict:
        now = datetime.now(timezone.utc)
        doc_ref = self.client.collection(self.collection_name).document(user_id)
        existing = doc_ref.get()

        payload = {
            **data,
            "userId": user_id,
            "updatedAt": now,
        }
        if not existing.exists:
            payload["createdAt"] = now

        doc_ref.set(payload, merge=True)
        fresh = doc_ref.get().to_dict() or {}
        fresh["userId"] = user_id
        return fresh
