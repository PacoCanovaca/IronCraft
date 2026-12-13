from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.exercise import EquipmentType, Exercise, ExerciseType, MuscleGroup


class ExerciseRepository:
    def __init__(self, db: AsyncSession) -> None:
        self.db = db

    async def list_exercises(
        self,
        *,
        muscle_group: MuscleGroup | None = None,
        equipment: EquipmentType | None = None,
        exercise_type: ExerciseType | None = None,
        search: str | None = None,
    ) -> list[Exercise]:
        stmt = select(Exercise).where(Exercise.deleted_at.is_(None))

        if muscle_group is not None:
            stmt = stmt.where(Exercise.muscle_group == muscle_group)
        if equipment is not None:
            stmt = stmt.where(Exercise.equipment == equipment)
        if exercise_type is not None:
            stmt = stmt.where(Exercise.exercise_type == exercise_type)
        if search is not None and search.strip():
            stmt = stmt.where(Exercise.name.ilike(f"%{search.strip()}%"))

        stmt = stmt.order_by(Exercise.name.asc())
        result = await self.db.execute(stmt)
        return list(result.scalars().all())
