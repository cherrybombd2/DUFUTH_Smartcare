from __future__ import annotations

from pydantic import BaseModel, Field


class AdminDoctorCreateRequest(BaseModel):
    department_id: str
    full_name: str
    user_id: str | None = None
    gender: str | None = None
    specialty: str | None = None
    bio: str | None = None
    consultation_mode: str | None = None
    years_of_experience: int | None = None
    is_active: bool = True


class AdminDoctorUpdateRequest(BaseModel):
    department_id: str | None = None
    full_name: str | None = None
    user_id: str | None = None
    gender: str | None = None
    specialty: str | None = None
    bio: str | None = None
    consultation_mode: str | None = None
    years_of_experience: int | None = None
    is_active: bool | None = None
    force_deactivate: bool = False


class AdminDoctorResponse(BaseModel):
    id: str
    department_id: str = Field(alias="departmentId")
    full_name: str = Field(alias="fullName")
    user_id: str | None = Field(default=None, alias="userId")
    linked_account_name: str | None = Field(default=None, alias="linkedAccountName")
    linked_account_email: str | None = Field(
        default=None,
        alias="linkedAccountEmail",
    )
    gender: str | None = None
    specialty: str | None = None
    bio: str | None = None
    consultation_mode: str | None = Field(default=None, alias="consultationMode")
    years_of_experience: int | None = Field(default=None, alias="yearsOfExperience")
    is_active: bool = Field(alias="isActive")


class AdminDoctorUserLookupResponse(BaseModel):
    uid: str
    full_name: str | None = Field(default=None, alias="fullName")
    email: str | None = None
    role: str | None = None
    status: str | None = None
    gender: str | None = None
