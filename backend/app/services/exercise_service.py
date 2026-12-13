from sqlalchemy.ext.asyncio import AsyncSession

from app.models.exercise import EquipmentType, ExerciseType, MuscleGroup
from app.repositories.exercise_repository import ExerciseRepository
from app.schemas.exercise import ExerciseResponse


class ExerciseService:
    def __init__(self, db: AsyncSession) -> None:
        self.exercises = ExerciseRepository(db)

    async def list_exercises(
        self,
        *,
        muscle_group: MuscleGroup | None = None,
        equipment: EquipmentType | None = None,
        exercise_type: ExerciseType | None = None,
        search: str | None = None,
    ) -> list[ExerciseResponse]:
        items = await self.exercises.list_exercises(
            muscle_group=muscle_group,
            equipment=equipment,
            exercise_type=exercise_type,
            search=search,
        )
        return [ExerciseResponse.model_validate(item) for item in items]
