import uuid
from typing import Annotated

from fastapi import APIRouter, Depends, status

from app.api.deps import get_current_user, get_routine_service
from app.models.user import User
from app.schemas.auth import ApiResponse, MessageResponse
from app.schemas.routine import (
    RoutineCreateRequest,
    RoutineResponse,
    RoutineUpdateRequest,
)
from app.services.routine_service import RoutineService

router = APIRouter(prefix="/routines", tags=["routines"])


@router.get("", response_model=ApiResponse[list[RoutineResponse]])
async def list_routines(
    current_user: Annotated[User, Depends(get_current_user)],
    service: Annotated[RoutineService, Depends(get_routine_service)],
) -> ApiResponse[list[RoutineResponse]]:
    routines = await service.list_routines(current_user)
    return ApiResponse(data=routines, meta={"total": len(routines)})


@router.post(
    "",
    response_model=ApiResponse[RoutineResponse],
    status_code=status.HTTP_201_CREATED,
)
async def create_routine(
    payload: RoutineCreateRequest,
    current_user: Annotated[User, Depends(get_current_user)],
    service: Annotated[RoutineService, Depends(get_routine_service)],
) -> ApiResponse[RoutineResponse]:
    routine = await service.create_routine(payload, current_user)
    return ApiResponse(data=routine)


@router.get("/{routine_id}", response_model=ApiResponse[RoutineResponse])
async def get_routine(
    routine_id: uuid.UUID,
    current_user: Annotated[User, Depends(get_current_user)],
    service: Annotated[RoutineService, Depends(get_routine_service)],
) -> ApiResponse[RoutineResponse]:
    routine = await service.get_routine(routine_id, current_user)
    return ApiResponse(data=routine)


@router.patch("/{routine_id}", response_model=ApiResponse[RoutineResponse])
async def update_routine(
    routine_id: uuid.UUID,
    payload: RoutineUpdateRequest,
    current_user: Annotated[User, Depends(get_current_user)],
    service: Annotated[RoutineService, Depends(get_routine_service)],
) -> ApiResponse[RoutineResponse]:
    routine = await service.update_routine(routine_id, payload, current_user)
    return ApiResponse(data=routine)


@router.delete("/{routine_id}", response_model=ApiResponse[MessageResponse])
async def delete_routine(
    routine_id: uuid.UUID,
    current_user: Annotated[User, Depends(get_current_user)],
    service: Annotated[RoutineService, Depends(get_routine_service)],
) -> ApiResponse[MessageResponse]:
    await service.delete_routine(routine_id, current_user)
    return ApiResponse(data=MessageResponse(message="Routine deleted successfully."))
