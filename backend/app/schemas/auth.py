from pydantic import BaseModel, EmailStr

from app.schemas.user import CurrentUserResponse


class RegisterRequest(BaseModel):
    full_name: str
    phone: str | None = None
    gender: str | None = None
    date_of_birth: str | None = None
    address: str | None = None
    emergency_contact_name: str | None = None
    emergency_contact_phone: str | None = None
    medical_record_number: str | None = None


class VerifyTokenResponse(BaseModel):
    valid: bool
    user: CurrentUserResponse


class DeviceTokenRegisterRequest(BaseModel):
    token: str
    platform: str | None = None
