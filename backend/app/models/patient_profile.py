from dataclasses import dataclass
from datetime import date, datetime


@dataclass(slots=True)
class PatientProfileRecord:
    user_id: str
    gender: str | None
    date_of_birth: date | None
    address: str | None
    emergency_contact_name: str | None
    emergency_contact_phone: str | None
    medical_record_number: str | None
    created_at: datetime | None = None
    updated_at: datetime | None = None
