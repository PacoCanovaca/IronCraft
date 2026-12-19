import uuid

from sqlalchemy import desc, func, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.exercise import Exercise
from app.models.routine import Routine
from app.models.workout_session import SessionLog, WorkoutSession, WorkoutSessionStatus
from app.repositories.routine_repository import _routine_load_options
from app.schemas.dashboard import TopExerciseSummary


class DashboardRepository:
    def __init__(self, db: AsyncSession) -> None:
        self.db = db

    async def get_top_exercises(
        self,
        user_id: uuid.UUID,
        limit: int = 5,
    ) -> list[TopExerciseSummary]:
        sessions_count = func.count(func.distinct(SessionLog.session_id)).label(
            "sessions_count"
        )
        completed_sets_count = func.count(SessionLog.id).label("completed_sets_count")

        stmt = (
            select(
                Exercise.id,
                Exercise.slug,
                Exercise.name,
                Exercise.muscle_group,
                Exercise.equipment,
                Exercise.animation_url,
                sessions_count,
                completed_sets_count,
            )
            .join(SessionLog, SessionLog.exercise_id == Exercise.id)
            .join(WorkoutSession, WorkoutSession.id == SessionLog.session_id)
            .where(
                WorkoutSession.user_id == user_id,
                WorkoutSession.status == WorkoutSessionStatus.COMPLETED,
                WorkoutSession.deleted_at.is_(None),
                SessionLog.deleted_at.is_(None),
                SessionLog.completed.is_(True),
                Exercise.deleted_at.is_(None),
            )
            .group_by(Exercise.id)
            .order_by(desc(sessions_count), desc(completed_sets_count), Exercise.name.asc())
            .limit(limit)
        )
        result = await self.db.execute(stmt)
        return [
            TopExerciseSummary(
                exercise_id=row.id,
                slug=row.slug,
                name=row.name,
                muscle_group=row.muscle_group,
                equipment=row.equipment,
                animation_url=row.animation_url,
                sessions_count=int(row.sessions_count),
                completed_sets_count=int(row.completed_sets_count),
            )
            for row in result.all()
        ]

    async def get_recent_routines(
        self,
        user_id: uuid.UUID,
        limit: int = 4,
    ) -> list[Routine]:
        last_exec_subq = (
            select(
                WorkoutSession.routine_id.label("routine_id"),
                func.max(
                    func.coalesce(WorkoutSession.completed_at, WorkoutSession.started_at)
                ).label("last_executed_at"),
            )
            .where(
                WorkoutSession.user_id == user_id,
                WorkoutSession.deleted_at.is_(None),
                WorkoutSession.routine_id.is_not(None),
            )
            .group_by(WorkoutSession.routine_id)
            .subquery()
        )

        recency_expr = func.greatest(
            Routine.updated_at,
            func.coalesce(last_exec_subq.c.last_executed_at, Routine.updated_at),
        )

        stmt = (
            select(Routine)
            .outerjoin(last_exec_subq, last_exec_subq.c.routine_id == Routine.id)
            .where(Routine.user_id == user_id, Routine.deleted_at.is_(None))
            .options(_routine_load_options())
            .order_by(desc(recency_expr))
            .limit(limit)
        )
        result = await self.db.execute(stmt)
        return list(result.scalars().all())
