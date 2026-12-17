import uuid
from typing import Annotated

from fastapi import APIRouter, Depends, status

from app.api.deps import get_current_user, get_workout_session_service
from app.models.user import User
from app.schemas.auth import ApiResponse, MessageResponse
from app.schemas.workout_session import (
    SessionLogInput,
    SessionLogResponse,
    SessionLogUpdateRequest,
    WorkoutSessionCreateRequest,
    WorkoutSessionResponse,
    WorkoutSessionUpdateRequest,
)
from app.services.workout_session_service import WorkoutSessionService

router = APIRouter(prefix="/workout-sessions", tags=["workout-sessions"])


@router.get("", response_model=ApiResponse[list[WorkoutSessionResponse]])
async def list_workout_sessions(
    current_user: Annotated[User, Depends(get_current_user)],
    service: Annotated[WorkoutSessionService, Depends(get_workout_session_service)],
) -> ApiResponse[list[WorkoutSessionResponse]]:
    sessions = await service.list_sessions(current_user)
    return ApiResponse(data=sessions, meta={"total": len(sessions)})


@router.post(
    "",
    response_model=ApiResponse[WorkoutSessionResponse],
    status_code=status.HTTP_201_CREATED,
)
async def create_workout_session(
    payload: WorkoutSessionCreateRequest,
    current_user: Annotated[User, Depends(get_current_user)],
    service: Annotated[WorkoutSessionService, Depends(get_workout_session_service)],
) -> ApiResponse[WorkoutSessionResponse]:
    session = await service.create_session(payload, current_user)
    return ApiResponse(data=session)


@router.get("/{session_id}", response_model=ApiResponse[WorkoutSessionResponse])
async def get_workout_session(
    session_id: uuid.UUID,
    current_user: Annotated[User, Depends(get_current_user)],
    service: Annotated[WorkoutSessionService, Depends(get_workout_session_service)],
) -> ApiResponse[WorkoutSessionResponse]:
    session = await service.get_session(session_id, current_user)
    return ApiResponse(data=session)


@router.patch("/{session_id}", response_model=ApiResponse[WorkoutSessionResponse])
async def update_workout_session(
    session_id: uuid.UUID,
    payload: WorkoutSessionUpdateRequest,
    current_user: Annotated[User, Depends(get_current_user)],
    service: Annotated[WorkoutSessionService, Depends(get_workout_session_service)],
) -> ApiResponse[WorkoutSessionResponse]:
    session = await service.update_session(session_id, payload, current_user)
    return ApiResponse(data=session)


@router.delete("/{session_id}", response_model=ApiResponse[MessageResponse])
async def delete_workout_session(
    session_id: uuid.UUID,
    current_user: Annotated[User, Depends(get_current_user)],
    service: Annotated[WorkoutSessionService, Depends(get_workout_session_service)],
) -> ApiResponse[MessageResponse]:
    await service.delete_session(session_id, current_user)
    return ApiResponse(
        data=MessageResponse(message="Workout session deleted successfully.")
    )


@router.post(
    "/{session_id}/logs",
    response_model=ApiResponse[SessionLogResponse],
    status_code=status.HTTP_201_CREATED,
)
async def add_session_log(
    session_id: uuid.UUID,
    payload: SessionLogInput,
    current_user: Annotated[User, Depends(get_current_user)],
    service: Annotated[WorkoutSessionService, Depends(get_workout_session_service)],
) -> ApiResponse[SessionLogResponse]:
    log = await service.add_log(session_id, payload, current_user)
    return ApiResponse(data=log)


@router.patch(
    "/{session_id}/logs/{log_id}",
    response_model=ApiResponse[SessionLogResponse],
)
async def update_session_log(
    session_id: uuid.UUID,
    log_id: uuid.UUID,
    payload: SessionLogUpdateRequest,
    current_user: Annotated[User, Depends(get_current_user)],
    service: Annotated[WorkoutSessionService, Depends(get_workout_session_service)],
) -> ApiResponse[SessionLogResponse]:
    log = await service.update_log(session_id, log_id, payload, current_user)
    return ApiResponse(data=log)


@router.delete(
    "/{session_id}/logs/{log_id}",
    response_model=ApiResponse[MessageResponse],
)
async def delete_session_log(
    session_id: uuid.UUID,
    log_id: uuid.UUID,
    current_user: Annotated[User, Depends(get_current_user)],
    service: Annotated[WorkoutSessionService, Depends(get_workout_session_service)],
) -> ApiResponse[MessageResponse]:
    await service.delete_log(session_id, log_id, current_user)
    return ApiResponse(
        data=MessageResponse(message="Session log deleted successfully.")
    )
