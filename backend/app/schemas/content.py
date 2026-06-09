from __future__ import annotations

from pydantic import BaseModel, Field


class HospitalInfoResponse(BaseModel):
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


class FaqItemResponse(BaseModel):
    id: str
    question: str
    answer: str
    category: str | None = None
    sort_order: int = Field(alias="sortOrder")
    is_active: bool = Field(alias="isActive")
