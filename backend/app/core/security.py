from __future__ import annotations

from dataclasses import dataclass
import logging

from fastapi import HTTPException, status
from firebase_admin import exceptions as firebase_exceptions

from app.core.config import get_settings
from app.core.firebase import verify_id_token


logger = logging.getLogger(__name__)


@dataclass(slots=True)
class AuthenticatedUser:
    uid: str
    email: str | None = None
    name: str | None = None
    phone_number: str | None = None
    firebase_claims: dict | None = None


def decode_bearer_token(token: str) -> AuthenticatedUser:
    settings = get_settings()

    if settings.allow_test_auth and token.startswith("test-token:"):
        uid = token.split(":", maxsplit=1)[1]
        return AuthenticatedUser(
            uid=uid,
            email=f"{uid}@example.com",
            firebase_claims={"uid": uid, "email": f"{uid}@example.com"},
        )

    try:
        claims = verify_id_token(token)
    except ValueError as exc:
        detail = str(exc)
        logger.exception("Firebase token verification value error: %s", detail)
        config_problem = any(
            snippet in detail.lower()
            for snippet in (
                "initialize",
                "project id",
                "credential",
                "certificate",
            )
        )
        raise HTTPException(
            status_code=(
                status.HTTP_503_SERVICE_UNAVAILABLE
                if config_problem
                else status.HTTP_401_UNAUTHORIZED
            ),
            detail=(
                "Firebase Admin is not configured correctly."
                if config_problem
                else f"Firebase token could not be verified: {detail}"
            ),
        ) from exc
    except firebase_exceptions.FirebaseError as exc:
        logger.exception("Firebase token verification firebase error: %s", exc)
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail=f"Invalid or expired Firebase token: {exc}",
        ) from exc

    return AuthenticatedUser(
        uid=claims["uid"],
        email=claims.get("email"),
        name=claims.get("name"),
        phone_number=claims.get("phone_number"),
        firebase_claims=claims,
    )
