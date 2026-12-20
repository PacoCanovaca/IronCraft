import uuid

from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.orm import selectinload

from app.models.exercise import Exercise
from app.models.workout_session import SessionLog, WorkoutSession


def _session_load_options():
    return (
        selectinload(
            WorkoutSession.logs.and_(SessionLog.deleted_at.is_(None))
        ).selectinload(SessionLog.exercise),
        selectinload(WorkoutSession.client),
        selectinload(WorkoutSession.group),
    )


class WorkoutSessionRepository:
    def __init__(self, db: AsyncSession) -> None:
        self.db = db

    async def list_by_user(self, user_id: uuid.UUID) -> list[WorkoutSession]:
        stmt = (
            select(WorkoutSession)
            .where(
                WorkoutSession.user_id == user_id,
                WorkoutSession.deleted_at.is_(None),
            )
            .options(*_session_load_options())
            .order_by(WorkoutSession.started_at.desc())
        )
        result = await self.db.execute(stmt)
        return list(result.scalars().all())

    async def get_by_id(self, session_id: uuid.UUID) -> WorkoutSession | None:
        stmt = (
            select(WorkoutSession)
            .where(
                WorkoutSession.id == session_id,
                WorkoutSession.deleted_at.is_(None),
            )
            .options(*_session_load_options())
        )
        result = await self.db.execute(stmt)
        return result.scalar_one_or_none()

    async def get_log_by_id(
        self,
        session_id: uuid.UUID,
        log_id: uuid.UUID,
    ) -> SessionLog | None:
        stmt = (
            select(SessionLog)
            .where(
                SessionLog.id == log_id,
                SessionLog.session_id == session_id,
                SessionLog.deleted_at.is_(None),
            )
            .options(selectinload(SessionLog.exercise))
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

    async def create(self, session: WorkoutSession) -> WorkoutSession:
        self.db.add(session)
        await self.db.flush()
        return session

    async def add_log(self, log: SessionLog) -> SessionLog:
        self.db.add(log)
        await self.db.flush()
        return log

    async def soft_delete(self, session: WorkoutSession) -> None:
        session.soft_delete()
        for log in session.logs:
            if not log.is_deleted:
                log.soft_delete()
        await self.db.flush()
