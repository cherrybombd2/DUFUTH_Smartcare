from __future__ import annotations

from pydantic import BaseModel, Field


class AdminDepartmentCreateRequest(BaseModel):
    name: str
    description: str | None = None
    icon: str | None = None
    is_active: bool = True


class AdminDepartmentUpdateRequest(BaseModel):
    name: str | None = None
    description: str | None = None
    icon: str | None = None
    is_active: bool | None = None


class AdminDepartmentResponse(BaseModel):
    id: str
    name: str
    description: str | None = None
    icon: str | None = None
    is_active: bool = Field(alias="isActive")
