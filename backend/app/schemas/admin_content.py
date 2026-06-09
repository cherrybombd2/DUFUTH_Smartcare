from __future__ import annotations

from pydantic import BaseModel, Field


class AdminHospitalInfoUpsertRequest(BaseModel):
    hospital_name: str
    tagline: str | None = None
    address: str | None = None
    phone: str | None = None
    email: str | None = None
    emergency_phone: str | None = None
    working_hours: str | None = None
    visiting_hours: str | None = None
    website: str | None = None
    directions: str | None = None
    about: str | None = None
    notice: str | None = None


class AdminHospitalInfoResponse(BaseModel):
    id: str
    hospital_name: str = Field(alias="hospitalName")
    tagline: str | None = None
    address: str | None = None
    phone: str | None = None
    email: str | None = None
    emergency_phone: str | None = Field(default=None, alias="emergencyPhone")
    working_hours: str | None = Field(default=None, alias="workingHours")
    visiting_hours: str | None = Field(default=None, alias="visitingHours")
    website: str | None = None
    directions: str | None = None
    about: str | None = None
    notice: str | None = None


class AdminFaqCreateRequest(BaseModel):
    question: str
    answer: str
    category: str | None = None
    sort_order: int = 0
    is_active: bool = True


class AdminFaqUpdateRequest(BaseModel):
    question: str | None = None
    answer: str | None = None
    category: str | None = None
    sort_order: int | None = None
    is_active: bool | None = None


class AdminFaqResponse(BaseModel):
    id: str
    question: str
    answer: str
    category: str | None = None
    sort_order: int = Field(alias="sortOrder")
    is_active: bool = Field(alias="isActive")
