from __future__ import annotations

import json
from threading import Lock

import firebase_admin
from firebase_admin import auth, credentials, firestore, messaging

from app.core.config import get_settings


_app_lock = Lock()
_firebase_app: firebase_admin.App | None = None
_firestore_client: firestore.Client | None = None


def get_firebase_app() -> firebase_admin.App:
    global _firebase_app

    if _firebase_app is not None:
        return _firebase_app

    settings = get_settings()

    with _app_lock:
        if _firebase_app is not None:
            return _firebase_app

        if settings.firebase_credentials_json:
            credential = credentials.Certificate(
                json.loads(settings.firebase_credentials_json)
            )
            options = (
                {"projectId": settings.firebase_project_id}
                if settings.firebase_project_id
                else None
            )
            _firebase_app = firebase_admin.initialize_app(credential, options=options)
        elif settings.firebase_credentials_path:
            credential = credentials.Certificate(str(settings.firebase_credentials_path))
            options = (
                {"projectId": settings.firebase_project_id}
                if settings.firebase_project_id
                else None
            )
            _firebase_app = firebase_admin.initialize_app(credential, options=options)
        elif _firebase_app is None:
            _firebase_app = firebase_admin.initialize_app()

    return _firebase_app


def get_firestore_client() -> firestore.Client:
    global _firestore_client

    if _firestore_client is not None:
        return _firestore_client

    with _app_lock:
        if _firestore_client is None:
            _firestore_client = firestore.client(app=get_firebase_app())

    return _firestore_client


def verify_id_token(token: str) -> dict:
    settings = get_settings()
    return auth.verify_id_token(
        token,
        app=get_firebase_app(),
        clock_skew_seconds=settings.firebase_clock_skew_seconds,
    )


def send_multicast_notification(
    *,
    tokens: list[str],
    title: str,
    body: str,
    data: dict[str, str] | None = None,
) -> messaging.BatchResponse | None:
    clean_tokens = [token for token in tokens if token]
    if not clean_tokens:
        return None

    message = messaging.MulticastMessage(
        tokens=clean_tokens,
        notification=messaging.Notification(title=title, body=body),
        data=data or {},
    )
    return messaging.send_each_for_multicast(message, app=get_firebase_app())
