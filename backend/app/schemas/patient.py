from pydantic import BaseModel


class PatientProfileBase(BaseModel):
    gender: str | None = None
    date_of_birth: str | None = None
    address: str | None = None
    emergency_contact_name: str | None = None
    emergency_contact_phone: str | None = None
    medical_record_number: str | None = None


class PatientProfileUpdate(PatientProfileBase):
    full_name: str | None = None
    phone: str | None = None


class PatientProfileResponse(PatientProfileBase):
    user_id: str
