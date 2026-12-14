import uuid
from datetime import datetime

from pydantic import BaseModel, ConfigDict

from app.models.exercise import EquipmentType, ExerciseType, MuscleGroup


class ExerciseResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: uuid.UUID
    slug: str
    name: str
    description: str | None
    animation_url: str | None
    muscle_group: MuscleGroup
    equipment: EquipmentType
    exercise_type: ExerciseType
    created_at: datetime
