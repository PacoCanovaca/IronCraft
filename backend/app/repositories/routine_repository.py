import uuid

from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.orm import selectinload

from app.models.exercise import Exercise
from app.models.routine import BlockExercise, Routine, WorkoutBlock


def _routine_load_options():
    return (
        selectinload(Routine.blocks.and_(WorkoutBlock.deleted_at.is_(None)))
        .selectinload(WorkoutBlock.exercises.and_(BlockExercise.deleted_at.is_(None)))
        .selectinload(BlockExercise.exercise)
    )


class RoutineRepository:
    def __init__(self, db: AsyncSession) -> None:
        self.db = db

    async def list_by_user(self, user_id: uuid.UUID) -> list[Routine]:
        stmt = (
            select(Routine)
            .where(Routine.user_id == user_id, Routine.deleted_at.is_(None))
            .options(_routine_load_options())
            .order_by(Routine.created_at.desc())
        )
        result = await self.db.execute(stmt)
        return list(result.scalars().all())

    async def get_by_id(self, routine_id: uuid.UUID) -> Routine | None:
        stmt = (
            select(Routine)
            .where(Routine.id == routine_id, Routine.deleted_at.is_(None))
            .options(_routine_load_options())
        )
        result = await self.db.execute(stmt)
        return result.scalar_one_or_none()

    async def get_existing_exercise_ids(
        self,
        exercise_ids: set[uuid.UUID],
    ) -> set[uuid.UUID]:
        if not exercise_ids:
            return set()
        stmt = select(Exercise.id).where(
            Exercise.id.in_(exercise_ids),
            Exercise.deleted_at.is_(None),
        )
        result = await self.db.execute(stmt)
        return set(result.scalars().all())

    async def create(self, routine: Routine) -> Routine:
        self.db.add(routine)
        await self.db.flush()
        return routine

    async def soft_delete(self, routine: Routine) -> None:
        routine.soft_delete()
        for block in routine.blocks:
            if not block.is_deleted:
                block.soft_delete()
            for item in block.exercises:
                if not item.is_deleted:
                    item.soft_delete()
        await self.db.flush()
