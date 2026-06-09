from fastapi import APIRouter, Depends, status

from app.core.dependencies import get_auth_service, get_current_auth_user
from app.core.security import AuthenticatedUser
from app.schemas.auth import (
    DeviceTokenRegisterRequest,
    RegisterRequest,
    VerifyTokenResponse,
)
from app.schemas.patient import PatientProfileResponse, PatientProfileUpdate
from app.schemas.user import CurrentUserResponse
from app.services.auth_service import AuthService


router = APIRouter()


@router.post("/verify-token", response_model=VerifyTokenResponse)
def verify_token(
    auth_user: AuthenticatedUser = Depends(get_current_auth_user),
    auth_service: AuthService = Depends(get_auth_service),
) -> VerifyTokenResponse:
    profile_bundle = auth_service.get_profile_bundle(auth_user.uid)
    return VerifyTokenResponse(
        valid=True,
        user=CurrentUserResponse.from_bundle(auth_user, profile_bundle),
    )


@router.get("/me", response_model=CurrentUserResponse)
def get_me(
    auth_user: AuthenticatedUser = Depends(get_current_auth_user),
    auth_service: AuthService = Depends(get_auth_service),
) -> CurrentUserResponse:
    profile_bundle = auth_service.get_profile_bundle(auth_user.uid)
    return CurrentUserResponse.from_bundle(auth_user, profile_bundle)


@router.post(
    "/register",
    response_model=CurrentUserResponse,
    status_code=status.HTTP_201_CREATED,
)
def register(
    payload: RegisterRequest,
    auth_user: AuthenticatedUser = Depends(get_current_auth_user),
    auth_service: AuthService = Depends(get_auth_service),
) -> CurrentUserResponse:
    profile_bundle = auth_service.register_patient(auth_user, payload)
    return CurrentUserResponse.from_bundle(auth_user, profile_bundle)


@router.patch("/me", response_model=CurrentUserResponse)
def update_me(
    payload: PatientProfileUpdate,
    auth_user: AuthenticatedUser = Depends(get_current_auth_user),
    auth_service: AuthService = Depends(get_auth_service),
) -> CurrentUserResponse:
    profile_bundle = auth_service.update_patient_profile(auth_user.uid, payload)
    return CurrentUserResponse.from_bundle(auth_user, profile_bundle)


@router.post("/device-token")
def register_device_token(
    payload: DeviceTokenRegisterRequest,
    auth_user: AuthenticatedUser = Depends(get_current_auth_user),
    auth_service: AuthService = Depends(get_auth_service),
) -> dict[str, object]:
    return auth_service.register_device_token(auth_user, payload)
