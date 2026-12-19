from typing import Annotated

from fastapi import APIRouter, Depends, status

from app.api.deps import get_auth_service, get_current_user
from app.models.user import User
from app.schemas.auth import (
    ApiResponse,
    AuthResponse,
    ForgotPasswordRequest,
    LoginRequest,
    LogoutRequest,
    MessageResponse,
    RefreshRequest,
    RegisterRequest,
    ResetPasswordRequest,
    TokenPairResponse,
    UserResponse,
)
from app.services.auth_service import AuthService

router = APIRouter(prefix="/auth", tags=["auth"])


@router.post(
    "/register",
    response_model=ApiResponse[AuthResponse],
    status_code=status.HTTP_201_CREATED,
)
async def register(
    payload: RegisterRequest,
    service: Annotated[AuthService, Depends(get_auth_service)],
) -> ApiResponse[AuthResponse]:
    result = await service.register(payload)
    return ApiResponse(data=result)


@router.post("/login", response_model=ApiResponse[AuthResponse])
async def login(
    payload: LoginRequest,
    service: Annotated[AuthService, Depends(get_auth_service)],
) -> ApiResponse[AuthResponse]:
    result = await service.login(payload)
    return ApiResponse(data=result)


@router.post("/refresh", response_model=ApiResponse[TokenPairResponse])
async def refresh(
    payload: RefreshRequest,
    service: Annotated[AuthService, Depends(get_auth_service)],
) -> ApiResponse[TokenPairResponse]:
    tokens = await service.refresh(payload.refresh_token)
    return ApiResponse(data=tokens)


@router.get("/me", response_model=ApiResponse[UserResponse])
async def me(
    current_user: Annotated[User, Depends(get_current_user)],
) -> ApiResponse[UserResponse]:
    return ApiResponse(data=UserResponse.model_validate(current_user))


@router.post("/forgot-password", response_model=ApiResponse[MessageResponse])
async def forgot_password(
    payload: ForgotPasswordRequest,
    service: Annotated[AuthService, Depends(get_auth_service)],
) -> ApiResponse[MessageResponse]:
    dev_reset_url = await service.request_password_reset(payload.email)
    meta = {"dev_reset_url": dev_reset_url} if dev_reset_url else {}
    return ApiResponse(
        data=MessageResponse(
            message="If an account exists for this email, a password reset link has been sent."
        ),
        meta=meta,
    )


@router.post("/reset-password", response_model=ApiResponse[MessageResponse])
async def reset_password(
    payload: ResetPasswordRequest,
    service: Annotated[AuthService, Depends(get_auth_service)],
) -> ApiResponse[MessageResponse]:
    await service.reset_password(
        token=payload.token,
        new_password=payload.new_password,
    )
    return ApiResponse(data=MessageResponse(message="Password has been reset successfully."))


@router.post("/logout", response_model=ApiResponse[MessageResponse])
async def logout(
    current_user: Annotated[User, Depends(get_current_user)],
    service: Annotated[AuthService, Depends(get_auth_service)],
    payload: LogoutRequest | None = None,
) -> ApiResponse[MessageResponse]:
    await service.logout(
        current_user,
        refresh_token=payload.refresh_token if payload else None,
    )
    return ApiResponse(data=MessageResponse(message="Logged out successfully."))
