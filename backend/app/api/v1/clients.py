import uuid
from typing import Annotated

from fastapi import APIRouter, Depends, status

from app.api.deps import get_trainer_service, require_roles
from app.models.user import User, UserRole
from app.schemas.auth import ApiResponse, MessageResponse
from app.schemas.trainer import ClientCreateRequest, ClientResponse, ClientUpdateRequest
from app.services.trainer_service import TrainerService

router = APIRouter(prefix="/clients", tags=["clients"])
trainer_or_admin = require_roles(UserRole.TRAINER, UserRole.ADMIN)


@router.get("", response_model=ApiResponse[list[ClientResponse]])
async def list_clients(
    current_user: Annotated[User, Depends(trainer_or_admin)],
    service: Annotated[TrainerService, Depends(get_trainer_service)],
) -> ApiResponse[list[ClientResponse]]:
    clients = await service.list_clients(current_user)
    return ApiResponse(data=clients, meta={"total": len(clients)})


@router.post(
    "",
    response_model=ApiResponse[ClientResponse],
    status_code=status.HTTP_201_CREATED,
)
async def create_client(
    payload: ClientCreateRequest,
    current_user: Annotated[User, Depends(trainer_or_admin)],
    service: Annotated[TrainerService, Depends(get_trainer_service)],
) -> ApiResponse[ClientResponse]:
    client = await service.create_client(payload, current_user)
    return ApiResponse(data=client)


@router.get("/{client_id}", response_model=ApiResponse[ClientResponse])
async def get_client(
    client_id: uuid.UUID,
    current_user: Annotated[User, Depends(trainer_or_admin)],
    service: Annotated[TrainerService, Depends(get_trainer_service)],
) -> ApiResponse[ClientResponse]:
    client = await service.get_client(client_id, current_user)
    return ApiResponse(data=client)


@router.patch("/{client_id}", response_model=ApiResponse[ClientResponse])
async def update_client(
    client_id: uuid.UUID,
    payload: ClientUpdateRequest,
    current_user: Annotated[User, Depends(trainer_or_admin)],
    service: Annotated[TrainerService, Depends(get_trainer_service)],
) -> ApiResponse[ClientResponse]:
    client = await service.update_client(client_id, payload, current_user)
    return ApiResponse(data=client)


@router.delete("/{client_id}", response_model=ApiResponse[MessageResponse])
async def delete_client(
    client_id: uuid.UUID,
    current_user: Annotated[User, Depends(trainer_or_admin)],
    service: Annotated[TrainerService, Depends(get_trainer_service)],
) -> ApiResponse[MessageResponse]:
    await service.delete_client(client_id, current_user)
    return ApiResponse(data=MessageResponse(message="Client deleted successfully."))
