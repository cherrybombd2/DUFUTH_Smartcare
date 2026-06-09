from __future__ import annotations

from pydantic import BaseModel, Field


class DepartmentResponse(BaseModel):
    id: str
    name: str
    description: str | None = None
    icon: str | None = None
    is_active: bool = Field(alias="isActive")


class DoctorResponse(BaseModel):
    id: str
    department_id: str = Field(alias="departmentId")
    full_name: str = Field(alias="fullName")
    gender: str | None = None
    specialty: str | None = None
    bio: str | None = None
    consultation_mode: str | None = Field(default=None, alias="consultationMode")
    years_of_experience: int | None = Field(default=None, alias="yearsOfExperience")
    is_active: bool = Field(alias="isActive")


class AvailabilitySlotResponse(BaseModel):
    id: str
    department_id: str = Field(alias="departmentId")
    doctor_id: str = Field(alias="doctorId")
    date: str
    start_time: str = Field(alias="startTime")
    end_time: str = Field(alias="endTime")
    status: str


class AppointmentCreateRequest(BaseModel):
    department_id: str
    doctor_id: str
    slot_id: str


class AppointmentRescheduleRequest(AppointmentCreateRequest):
    pass


class AppointmentResponse(BaseModel):
    id: str
    patient_uid: str = Field(alias="patientUid")
    department_id: str = Field(alias="departmentId")
    department_name: str = Field(alias="departmentName")
    doctor_id: str = Field(alias="doctorId")
    doctor_name: str = Field(alias="doctorName")
    doctor_gender: str | None = Field(default=None, alias="doctorGender")
    slot_id: str = Field(alias="slotId")
    appointment_date: str = Field(alias="appointmentDate")
    start_time: str = Field(alias="startTime")
    end_time: str = Field(alias="endTime")
    status: str


class AppointmentListResponse(BaseModel):
    id: str
    department_id: str = Field(alias="departmentId")
    department_name: str = Field(alias="departmentName")
    doctor_id: str = Field(alias="doctorId")
    doctor_name: str = Field(alias="doctorName")
    doctor_gender: str | None = Field(default=None, alias="doctorGender")
    slot_id: str = Field(alias="slotId")
    appointment_date: str = Field(alias="appointmentDate")
    start_time: str = Field(alias="startTime")
    end_time: str = Field(alias="endTime")
    status: str


class AdminAppointmentListResponse(BaseModel):
    id: str
    patient_uid: str = Field(alias="patientUid")
    department_name: str = Field(alias="departmentName")
    doctor_name: str = Field(alias="doctorName")
    appointment_date: str = Field(alias="appointmentDate")
    start_time: str = Field(alias="startTime")
    end_time: str = Field(alias="endTime")
    status: str


class AppointmentCancelResponse(AppointmentResponse):
    pass


class AppointmentRescheduleResponse(AppointmentResponse):
    pass
