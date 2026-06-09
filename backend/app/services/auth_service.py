from __future__ import annotations

from app.core.security import AuthenticatedUser
from app.repositories.device_token_repo import DeviceTokenRepository
from app.repositories.patient_repo import PatientRepository
from app.repositories.user_repo import UserRepository
from app.schemas.auth import DeviceTokenRegisterRequest, RegisterRequest
from app.schemas.patient import PatientProfileUpdate


class AuthService:
    def __init__(
        self,
        user_repo: UserRepository,
        patient_repo: PatientRepository,
        device_token_repo: DeviceTokenRepository,
    ) -> None:
        self.user_repo = user_repo
        self.patient_repo = patient_repo
        self.device_token_repo = device_token_repo

    def get_profile_bundle(self, uid: str) -> dict:
        return {
            "user": self.user_repo.get_by_id(uid),
            "patient_profile": self.patient_repo.get_by_user_id(uid),
        }

    def register_patient(
        self,
        auth_user: AuthenticatedUser,
        payload: RegisterRequest,
    ) -> dict:
        user_record = self.user_repo.upsert(
            auth_user.uid,
            {
                "role": "patient",
                "fullName": payload.full_name,
                "email": auth_user.email,
                "phone": payload.phone or auth_user.phone_number,
                "status": "active",
            },
        )
        patient_record = self.patient_repo.upsert(
            auth_user.uid,
            {
                "gender": payload.gender,
                "dateOfBirth": payload.date_of_birth,
                "address": payload.address,
                "emergencyContactName": payload.emergency_contact_name,
                "emergencyContactPhone": payload.emergency_contact_phone,
                "medicalRecordNumber": payload.medical_record_number,
            },
        )
        return {"user": user_record, "patient_profile": patient_record}

    def update_patient_profile(self, uid: str, payload: PatientProfileUpdate) -> dict:
        user_updates = {}
        if payload.full_name is not None:
            user_updates["fullName"] = payload.full_name
        if payload.phone is not None:
            user_updates["phone"] = payload.phone

        if user_updates:
            self.user_repo.upsert(uid, user_updates)

        patient_updates = {
            "gender": payload.gender,
            "dateOfBirth": payload.date_of_birth,
            "address": payload.address,
            "emergencyContactName": payload.emergency_contact_name,
            "emergencyContactPhone": payload.emergency_contact_phone,
            "medicalRecordNumber": payload.medical_record_number,
        }
        filtered_updates = {
            key: value for key, value in patient_updates.items() if value is not None
        }
        if filtered_updates:
            self.patient_repo.upsert(uid, filtered_updates)

        return self.get_profile_bundle(uid)

    def register_device_token(
        self,
        auth_user: AuthenticatedUser,
        payload: DeviceTokenRegisterRequest,
    ) -> dict:
        token_record = self.device_token_repo.upsert(
            user_uid=auth_user.uid,
            token=payload.token,
            platform=payload.platform,
        )
        return {
            "success": True,
            "token_id": token_record["id"],
        }
