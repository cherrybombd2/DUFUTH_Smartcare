from __future__ import annotations

from pydantic import BaseModel, Field


class AdminUserResponse(BaseModel):
    uid: str
    full_name: str | None = Field(default=None, alias="fullName")
    email: str | None = None
    phone: str | None = None
    role: str
    status: str | None = None


class AdminUserUpdateRequest(BaseModel):
    status: str
