import uuid
from typing import Annotated

from fastapi import APIRouter, Depends, status

from app.api.deps import get_trainer_service, require_roles
from app.models.user import User, UserRole
from app.schemas.auth import ApiResponse, MessageResponse
from app.schemas.trainer import (
    ClientGroupCreateRequest,
    ClientGroupResponse,
    ClientGroupUpdateRequest,
)
from app.services.trainer_service import TrainerService

router = APIRouter(prefix="/client-groups", tags=["client-groups"])
trainer_or_admin = require_roles(UserRole.TRAINER, UserRole.ADMIN)


@router.get("", response_model=ApiResponse[list[ClientGroupResponse]])
async def list_client_groups(
    current_user: Annotated[User, Depends(trainer_or_admin)],
    service: Annotated[TrainerService, Depends(get_trainer_service)],
) -> ApiResponse[list[ClientGroupResponse]]:
    groups = await service.list_groups(current_user)
    return ApiResponse(data=groups, meta={"total": len(groups)})


@router.post(
    "",
    response_model=ApiResponse[ClientGroupResponse],
    status_code=status.HTTP_201_CREATED,
)
async def create_client_group(
    payload: ClientGroupCreateRequest,
    current_user: Annotated[User, Depends(trainer_or_admin)],
    service: Annotated[TrainerService, Depends(get_trainer_service)],
) -> ApiResponse[ClientGroupResponse]:
    group = await service.create_group(payload, current_user)
    return ApiResponse(data=group)


@router.get("/{group_id}", response_model=ApiResponse[ClientGroupResponse])
async def get_client_group(
    group_id: uuid.UUID,
    current_user: Annotated[User, Depends(trainer_or_admin)],
    service: Annotated[TrainerService, Depends(get_trainer_service)],
) -> ApiResponse[ClientGroupResponse]:
    group = await service.get_group(group_id, current_user)
    return ApiResponse(data=group)


@router.patch("/{group_id}", response_model=ApiResponse[ClientGroupResponse])
async def update_client_group(
    group_id: uuid.UUID,
    payload: ClientGroupUpdateRequest,
    current_user: Annotated[User, Depends(trainer_or_admin)],
    service: Annotated[TrainerService, Depends(get_trainer_service)],
) -> ApiResponse[ClientGroupResponse]:
    group = await service.update_group(group_id, payload, current_user)
    return ApiResponse(data=group)


@router.delete("/{group_id}", response_model=ApiResponse[MessageResponse])
async def delete_client_group(
    group_id: uuid.UUID,
    current_user: Annotated[User, Depends(trainer_or_admin)],
    service: Annotated[TrainerService, Depends(get_trainer_service)],
) -> ApiResponse[MessageResponse]:
    await service.delete_group(group_id, current_user)
    return ApiResponse(data=MessageResponse(message="Client group deleted successfully."))
