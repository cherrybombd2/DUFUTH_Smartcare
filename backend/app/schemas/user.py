from __future__ import annotations

from pydantic import BaseModel, ConfigDict, EmailStr

from app.core.security import AuthenticatedUser


class UserProfileResponse(BaseModel):
    uid: str
    role: str
    full_name: str | None = None
    email: EmailStr | None = None
    phone: str | None = None
    status: str | None = None


class PatientProfileEmbedded(BaseModel):
    gender: str | None = None
    date_of_birth: str | None = None
    address: str | None = None
    emergency_contact_name: str | None = None
    emergency_contact_phone: str | None = None
    medical_record_number: str | None = None


class CurrentUserResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    uid: str
    email: EmailStr | None = None
    firebase_display_name: str | None = None
    role: str
    status: str | None = None
    profile_complete: bool
    user: UserProfileResponse | None = None
    patient_profile: PatientProfileEmbedded | None = None

    @classmethod
    def from_bundle(
        cls,
        auth_user: AuthenticatedUser,
        bundle: dict,
    ) -> "CurrentUserResponse":
        user_record = bundle.get("user")
        patient_record = bundle.get("patient_profile")

        return cls(
            uid=auth_user.uid,
            email=auth_user.email,
            firebase_display_name=auth_user.name,
            role=(user_record or {}).get("role", "patient"),
            status=(user_record or {}).get("status"),
            profile_complete=bool(
                user_record
                and (
                    (user_record or {}).get("role") == "admin"
                    or (user_record or {}).get("role") == "doctor"
                    or patient_record
                )
            ),
            user=UserProfileResponse(
                uid=auth_user.uid,
                role=(user_record or {}).get("role", "patient"),
                full_name=(user_record or {}).get("fullName"),
                email=(user_record or {}).get("email", auth_user.email),
                phone=(user_record or {}).get("phone"),
                status=(user_record or {}).get("status"),
            )
            if user_record
            else None,
            patient_profile=PatientProfileEmbedded(
                gender=patient_record.get("gender"),
                date_of_birth=patient_record.get("dateOfBirth"),
                address=patient_record.get("address"),
                emergency_contact_name=patient_record.get("emergencyContactName"),
                emergency_contact_phone=patient_record.get("emergencyContactPhone"),
                medical_record_number=patient_record.get("medicalRecordNumber"),
            )
            if patient_record
            else None,
        )
