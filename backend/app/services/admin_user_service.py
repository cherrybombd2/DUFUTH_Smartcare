from __future__ import annotations

from fastapi import HTTPException, status

from app.repositories.user_repo import UserRepository
from app.schemas.admin_user import AdminUserUpdateRequest


class AdminUserService:
    def __init__(self, *, user_repo: UserRepository) -> None:
        self.user_repo = user_repo

    def list_users(
        self,
        *,
        role: str | None = None,
        status_filter: str | None = None,
        query: str | None = None,
        limit: int = 200,
        offset: int = 0,
    ) -> list[dict]:
        return self.user_repo.list_all(
            role=role,
            status=status_filter,
            query=query,
            limit=limit,
            offset=offset,
        )

    def update_user(
        self,
        user_id: str,
        payload: AdminUserUpdateRequest,
        *,
        acting_admin_uid: str,
    ) -> dict:
        existing = self.user_repo.get_by_id(user_id)
        if not existing:
            raise HTTPException(
                status_code=status.HTTP_404_NOT_FOUND,
                detail="User account not found.",
            )

        if existing.get("role") == "admin":
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="Admin accounts cannot be activated or deactivated from this screen.",
            )

        if user_id == acting_admin_uid:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="You cannot deactivate the account you are currently using.",
            )

        normalized_status = payload.status.strip().lower()
        if normalized_status not in {"active", "inactive"}:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail="User status must be either active or inactive.",
            )

        return self.user_repo.upsert(
            user_id,
            {
                "status": normalized_status,
            },
        )
