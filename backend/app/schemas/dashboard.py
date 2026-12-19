import uuid

from pydantic import BaseModel, Field

from app.models.exercise import EquipmentType, MuscleGroup
from app.schemas.routine import RoutineResponse


class TopExerciseSummary(BaseModel):
    exercise_id: uuid.UUID
    slug: str
    name: str
    muscle_group: MuscleGroup
    equipment: EquipmentType
    animation_url: str | None = None
    sessions_count: int
    completed_sets_count: int


class DashboardSummaryResponse(BaseModel):
    top_exercises: list[TopExerciseSummary] = Field(default_factory=list)
    recent_routines: list[RoutineResponse] = Field(default_factory=list)
