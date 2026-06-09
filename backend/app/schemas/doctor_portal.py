from __future__ import annotations

from pydantic import BaseModel, Field


class DoctorProfileResponse(BaseModel):
    id: str
    user_id: str | None = Field(default=None, alias="userId")
    department_id: str = Field(alias="departmentId")
    department_name: str = Field(alias="departmentName")
    full_name: str = Field(alias="fullName")
    specialty: str | None = None
    bio: str | None = None
    consultation_mode: str | None = Field(default=None, alias="consultationMode")
    years_of_experience: int | None = Field(default=None, alias="yearsOfExperience")
    is_active: bool = Field(alias="isActive")
    email: str | None = None
    gender: str | None = None
    phone: str | None = None
    status: str | None = None


class DoctorAppointmentResponse(BaseModel):
    id: str
    patient_uid: str = Field(alias="patientUid")
    patient_name: str = Field(alias="patientName")
    patient_gender: str | None = Field(default=None, alias="patientGender")
    patient_email: str | None = Field(default=None, alias="patientEmail")
    patient_phone: str | None = Field(default=None, alias="patientPhone")
    department_id: str = Field(alias="departmentId")
    department_name: str = Field(alias="departmentName")
    doctor_id: str = Field(alias="doctorId")
    doctor_name: str = Field(alias="doctorName")
    slot_id: str = Field(alias="slotId")
    appointment_date: str = Field(alias="appointmentDate")
    start_time: str = Field(alias="startTime")
    end_time: str = Field(alias="endTime")
    status: str


class DoctorAppointmentListResponse(BaseModel):
    id: str
    patient_name: str = Field(alias="patientName")
    patient_gender: str | None = Field(default=None, alias="patientGender")
    department_name: str = Field(alias="departmentName")
    doctor_id: str = Field(alias="doctorId")
    doctor_name: str = Field(alias="doctorName")
    appointment_date: str = Field(alias="appointmentDate")
    start_time: str = Field(alias="startTime")
    end_time: str = Field(alias="endTime")
    status: str


class DoctorScheduleSlotResponse(BaseModel):
    id: str
    department_id: str = Field(alias="departmentId")
    department_name: str = Field(alias="departmentName")
    doctor_id: str = Field(alias="doctorId")
    doctor_name: str = Field(alias="doctorName")
    date: str
    start_time: str = Field(alias="startTime")
    end_time: str = Field(alias="endTime")
    status: str
    booked_by: str | None = Field(default=None, alias="bookedBy")
    appointment_id: str | None = Field(default=None, alias="appointmentId")
