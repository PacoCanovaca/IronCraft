from typing import Annotated

from fastapi import APIRouter, Depends, Query

from app.api.deps import get_current_user, get_exercise_service
from app.models.exercise import EquipmentType, ExerciseType, MuscleGroup
from app.models.user import User
from app.schemas.auth import ApiResponse
from app.schemas.exercise import ExerciseResponse
from app.services.exercise_service import ExerciseService

router = APIRouter(prefix="/exercises", tags=["exercises"])


@router.get("", response_model=ApiResponse[list[ExerciseResponse]])
async def list_exercises(
    _current_user: Annotated[User, Depends(get_current_user)],
    service: Annotated[ExerciseService, Depends(get_exercise_service)],
    muscle_group: Annotated[MuscleGroup | None, Query()] = None,
    equipment: Annotated[EquipmentType | None, Query()] = None,
    exercise_type: Annotated[ExerciseType | None, Query()] = None,
    search: Annotated[str | None, Query(max_length=120)] = None,
) -> ApiResponse[list[ExerciseResponse]]:
    exercises = await service.list_exercises(
        muscle_group=muscle_group,
        equipment=equipment,
        exercise_type=exercise_type,
        search=search,
    )
    return ApiResponse(data=exercises, meta={"total": len(exercises)})
