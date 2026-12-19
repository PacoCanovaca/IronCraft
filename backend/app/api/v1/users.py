from typing import Annotated

from fastapi import APIRouter, Depends

from app.api.deps import get_auth_service, get_current_user
from app.models.user import User
from app.schemas.auth import (
    ApiResponse,
    ChangePasswordRequest,
    MessageResponse,
    UpdateProfileRequest,
    UserResponse,
)
from app.services.auth_service import AuthService

router = APIRouter(prefix="/users", tags=["users"])


@router.patch("/me", response_model=ApiResponse[UserResponse])
async def update_me(
    payload: UpdateProfileRequest,
    current_user: Annotated[User, Depends(get_current_user)],
    service: Annotated[AuthService, Depends(get_auth_service)],
) -> ApiResponse[UserResponse]:
    updated = await service.update_profile(current_user, payload)
    return ApiResponse(data=updated)


@router.post("/me/change-password", response_model=ApiResponse[MessageResponse])
async def change_password(
    payload: ChangePasswordRequest,
    current_user: Annotated[User, Depends(get_current_user)],
    service: Annotated[AuthService, Depends(get_auth_service)],
) -> ApiResponse[MessageResponse]:
    await service.change_password(current_user, payload)
    return ApiResponse(data=MessageResponse(message="Password updated successfully."))
