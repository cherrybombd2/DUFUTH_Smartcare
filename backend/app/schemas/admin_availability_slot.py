from __future__ import annotations

from pydantic import BaseModel, Field, field_validator


class AdminAvailabilitySlotCreateRequest(BaseModel):
    department_id: str
    doctor_id: str
    date: str
    start_time: str
    end_time: str
    status: str = "available"

    @field_validator("status")
    @classmethod
    def validate_status(cls, value: str) -> str:
        if value not in {"available", "blocked"}:
            raise ValueError("Status must be available or blocked.")
        return value


class AdminAvailabilitySlotTimeRangeRequest(BaseModel):
    start_time: str
    end_time: str


class AdminAvailabilitySlotBulkCreateRequest(BaseModel):
    department_id: str
    doctor_id: str
    date: str
    slots: list[AdminAvailabilitySlotTimeRangeRequest]
    status: str = "available"

    @field_validator("status")
    @classmethod
    def validate_status(cls, value: str) -> str:
        if value not in {"available", "blocked"}:
            raise ValueError("Status must be available or blocked.")
        return value


class AdminAvailabilitySlotUpdateRequest(BaseModel):
    department_id: str | None = None
    doctor_id: str | None = None
    date: str | None = None
    start_time: str | None = None
    end_time: str | None = None
    status: str | None = None

    @field_validator("status")
    @classmethod
    def validate_status(cls, value: str | None) -> str | None:
        if value is None:
            return value
        if value not in {"available", "blocked"}:
            raise ValueError("Status must be available or blocked.")
        return value


class AdminAvailabilitySlotResponse(BaseModel):
    id: str
    department_id: str = Field(alias="departmentId")
    doctor_id: str = Field(alias="doctorId")
    date: str
    start_time: str = Field(alias="startTime")
    end_time: str = Field(alias="endTime")
    status: str
    booked_by: str | None = Field(default=None, alias="bookedBy")
    appointment_id: str | None = Field(default=None, alias="appointmentId")


class AdminAvailabilitySlotListResponse(BaseModel):
    id: str
    department_id: str = Field(alias="departmentId")
    doctor_id: str = Field(alias="doctorId")
    date: str
    start_time: str = Field(alias="startTime")
    end_time: str = Field(alias="endTime")
    status: str
