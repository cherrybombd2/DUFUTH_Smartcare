from __future__ import annotations

from pydantic import BaseModel, Field


class ReminderResponse(BaseModel):
    id: str
    appointment_id: str = Field(alias="appointmentId")
    patient_uid: str = Field(alias="patientUid")
    doctor_user_uid: str | None = Field(default=None, alias="doctorUserUid")
    patient_name: str | None = Field(default=None, alias="patientName")
    patient_gender: str | None = Field(default=None, alias="patientGender")
    department_name: str = Field(alias="departmentName")
    doctor_name: str = Field(alias="doctorName")
    doctor_gender: str | None = Field(default=None, alias="doctorGender")
    appointment_date: str = Field(alias="appointmentDate")
    start_time: str = Field(alias="startTime")
    end_time: str = Field(alias="endTime")
    remind_at: str = Field(alias="remindAt")
    title: str
    message: str
    reminder_type: str = Field(alias="type")
    status: str


class ReminderListResponse(BaseModel):
    id: str
    patient_name: str | None = Field(default=None, alias="patientName")
    patient_gender: str | None = Field(default=None, alias="patientGender")
    department_name: str = Field(alias="departmentName")
    doctor_name: str = Field(alias="doctorName")
    doctor_gender: str | None = Field(default=None, alias="doctorGender")
    appointment_date: str = Field(alias="appointmentDate")
    start_time: str = Field(alias="startTime")
    remind_at: str = Field(alias="remindAt")
    title: str
    message: str
    reminder_type: str = Field(alias="type")
    status: str


class ReminderUpdateRequest(BaseModel):
    status: str
