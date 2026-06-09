from __future__ import annotations

from typing import Annotated

from pydantic import BaseModel, Field


class AdminExpiredSlotCleanupRequest(BaseModel):
    grace_hours: Annotated[int, Field(default=24, alias="graceHours", ge=0, le=168)]
    department_id: Annotated[str | None, Field(default=None, alias="departmentId")]
    doctor_id: Annotated[str | None, Field(default=None, alias="doctorId")]

    model_config = {
        "populate_by_name": True,
    }


class AdminExpiredSlotCleanupResponse(BaseModel):
    checked: int
    matched: int
    deleted: int
    grace_hours: Annotated[int, Field(alias="graceHours")]
    applied: bool
