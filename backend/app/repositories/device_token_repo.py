from __future__ import annotations

from datetime import datetime, timezone
from hashlib import sha256

from google.cloud.firestore import Client

from app.core.firebase import get_firestore_client


class DeviceTokenRepository:
    collection_name = "device_tokens"

    def __init__(self, client: Client | None = None) -> None:
        self.client = client or get_firestore_client()

    def upsert(self, *, user_uid: str, token: str, platform: str | None = None) -> dict:
        now = datetime.now(timezone.utc)
        doc_id = self._doc_id(token)
        doc_ref = self.client.collection(self.collection_name).document(doc_id)
        existing = doc_ref.get()

        payload = {
            "userUid": user_uid,
            "token": token,
            "platform": platform,
            "isActive": True,
            "lastSeenAt": now,
            "updatedAt": now,
        }
        if not existing.exists:
            payload["createdAt"] = now

        doc_ref.set(payload, merge=True)
        fresh = doc_ref.get().to_dict() or {}
        fresh["id"] = doc_id
        return fresh

    def list_active_tokens_for_user(self, user_uid: str) -> list[str]:
        query = (
            self.client.collection(self.collection_name)
            .where("userUid", "==", user_uid)
            .where("isActive", "==", True)
        )
        tokens: list[str] = []
        for snapshot in query.stream():
            payload = snapshot.to_dict() or {}
            token = payload.get("token")
            if isinstance(token, str) and token.strip():
                tokens.append(token)
        return tokens

    def deactivate(self, token: str) -> None:
        doc_id = self._doc_id(token)
        self.client.collection(self.collection_name).document(doc_id).set(
            {
                "isActive": False,
                "updatedAt": datetime.now(timezone.utc),
            },
            merge=True,
        )

    def _doc_id(self, token: str) -> str:
        return f"device_{sha256(token.encode('utf-8')).hexdigest()}"
