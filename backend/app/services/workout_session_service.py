import uuid
from decimal import Decimal

from fastapi import status
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.exceptions import AppError
from app.models.base import utc_now
from app.models.routine import Routine, TimingProtocol
from app.models.user import User, UserRole
from app.models.workout_session import (
    SessionLog,
    SessionMode,
    WorkoutSession,
    WorkoutSessionStatus,
)
from app.repositories.routine_repository import RoutineRepository
from app.repositories.trainer_repository import TrainerRepository
from app.repositories.workout_session_repository import WorkoutSessionRepository
from app.schemas.workout_session import (
    SessionLogInput,
    SessionLogResponse,
    SessionLogUpdateRequest,
    WorkoutSessionCreateRequest,
    WorkoutSessionResponse,
    WorkoutSessionUpdateRequest,
)


class WorkoutSessionService:
    def __init__(self, db: AsyncSession) -> None:
        self.db = db
        self.sessions = WorkoutSessionRepository(db)
        self.routines = RoutineRepository(db)
        self.trainers = TrainerRepository(db)

    async def list_sessions(self, current_user: User) -> list[WorkoutSessionResponse]:
        items = await self.sessions.list_by_user(current_user.id)
        return [WorkoutSessionResponse.model_validate(item) for item in items]

    async def get_session(
        self,
        session_id: uuid.UUID,
        current_user: User,
    ) -> WorkoutSessionResponse:
        session = await self._get_owned_session(session_id, current_user)
        return WorkoutSessionResponse.model_validate(session)

    async def create_session(
        self,
        payload: WorkoutSessionCreateRequest,
        current_user: User,
    ) -> WorkoutSessionResponse:
        if payload.session_mode != SessionMode.NORMAL and current_user.role == UserRole.USER:
            raise AppError(
                status_code=status.HTTP_403_FORBIDDEN,
                code="FORBIDDEN",
                message="Only trainers can create personal or group training sessions",
            )

        if payload.session_mode == SessionMode.PERSONAL_TRAINING and payload.client_id is not None:
            client = await self.trainers.get_client_by_id(payload.client_id)
            if client is None:
                raise AppError(
                    status_code=status.HTTP_404_NOT_FOUND,
                    code="CLIENT_NOT_FOUND",
                    message="Client not found",
                )
            if client.trainer_id != current_user.id and current_user.role != UserRole.ADMIN:
                raise AppError(
                    status_code=status.HTTP_403_FORBIDDEN,
                    code="FORBIDDEN",
                    message="You do not have permission to assign sessions to this client",
                )

        if payload.session_mode == SessionMode.GROUP_TRAINING and payload.group_id is not None:
            group = await self.trainers.get_group_by_id(payload.group_id)
            if group is None:
                raise AppError(
                    status_code=status.HTTP_404_NOT_FOUND,
                    code="CLIENT_GROUP_NOT_FOUND",
                    message="Client group not found",
                )
            if group.trainer_id != current_user.id and current_user.role != UserRole.ADMIN:
                raise AppError(
                    status_code=status.HTTP_403_FORBIDDEN,
                    code="FORBIDDEN",
                    message="You do not have permission to assign sessions to this group",
                )

        routine: Routine | None = None
        if payload.routine_id is not None:
            routine = await self.routines.get_by_id(payload.routine_id)
            if routine is None:
                raise AppError(
                    status_code=status.HTTP_404_NOT_FOUND,
                    code="ROUTINE_NOT_FOUND",
                    message="Routine not found",
                )
            if routine.user_id != current_user.id:
                raise AppError(
                    status_code=status.HTTP_403_FORBIDDEN,
                    code="FORBIDDEN",
                    message="You do not have permission to start a session from this routine",
                )

        if payload.logs is not None:
            await self._validate_exercises_exist({log.exercise_id for log in payload.logs})
            initial_logs = self._build_logs(payload.logs)
        elif routine is not None:
            initial_logs = self._build_logs_from_routine(routine)
        else:
            initial_logs = []

        session_name = (
            payload.name.strip()
            if payload.name and payload.name.strip()
            else (routine.name if routine is not None else "Workout Session")
        )

        started_at = payload.started_at or utc_now()
        completed_at = utc_now() if payload.status == WorkoutSessionStatus.COMPLETED else None
        duration_seconds = payload.duration_seconds
        if completed_at is not None and duration_seconds is None:
            duration_seconds = max(0, int((completed_at - started_at).total_seconds()))

        session = WorkoutSession(
            user_id=current_user.id,
            routine_id=routine.id if routine is not None else None,
            session_mode=payload.session_mode,
            client_id=payload.client_id,
            group_id=payload.group_id,
            name=session_name,
            status=payload.status,
            started_at=started_at,
            completed_at=completed_at,
            duration_seconds=duration_seconds,
            notes=payload.notes.strip() if payload.notes else None,
            logs=initial_logs,
        )
        await self.sessions.create(session)
        created_id = session.id
        await self.db.commit()
        self.db.expire_all()
        refreshed = await self.sessions.get_by_id(created_id)
        assert refreshed is not None
        return WorkoutSessionResponse.model_validate(refreshed)

    async def update_session(
        self,
        session_id: uuid.UUID,
        payload: WorkoutSessionUpdateRequest,
        current_user: User,
    ) -> WorkoutSessionResponse:
        session = await self._get_owned_session(session_id, current_user)

        if payload.name is not None:
            session.name = payload.name.strip()
        if "notes" in payload.model_fields_set:
            session.notes = payload.notes.strip() if payload.notes else None
        if payload.duration_seconds is not None:
            session.duration_seconds = payload.duration_seconds
        if payload.status is not None:
            session.status = payload.status
            if payload.status == WorkoutSessionStatus.COMPLETED:
                now = utc_now()
                session.completed_at = session.completed_at or now
                if session.duration_seconds is None:
                    elapsed = int((session.completed_at - session.started_at).total_seconds())
                    session.duration_seconds = max(0, elapsed)
            elif payload.status == WorkoutSessionStatus.IN_PROGRESS:
                session.completed_at = None

        if payload.logs is not None:
            await self._validate_exercises_exist({log.exercise_id for log in payload.logs})
            for existing in session.logs:
                if not existing.is_deleted:
                    existing.soft_delete()
            session.logs.extend(self._build_logs(payload.logs))

        await self.db.commit()
        self.db.expire_all()
        refreshed = await self.sessions.get_by_id(session_id)
        assert refreshed is not None
        return WorkoutSessionResponse.model_validate(refreshed)

    async def add_log(
        self,
        session_id: uuid.UUID,
        payload: SessionLogInput,
        current_user: User,
    ) -> SessionLogResponse:
        session = await self._get_owned_session(session_id, current_user)
        await self._validate_exercises_exist({payload.exercise_id})

        log = SessionLog(
            session_id=session.id,
            workout_block_id=payload.workout_block_id,
            exercise_id=payload.exercise_id,
            order_index=payload.order_index,
            set_number=payload.set_number,
            reps_completed=payload.reps_completed,
            weight_kg=payload.weight_kg,
            rest_seconds=payload.rest_seconds,
            completed=payload.completed,
            notes=payload.notes.strip() if payload.notes else None,
        )
        await self.sessions.add_log(log)
        log_id = log.id
        await self.db.commit()
        self.db.expire_all()
        refreshed = await self.sessions.get_log_by_id(session_id, log_id)
        assert refreshed is not None
        return SessionLogResponse.model_validate(refreshed)

    async def update_log(
        self,
        session_id: uuid.UUID,
        log_id: uuid.UUID,
        payload: SessionLogUpdateRequest,
        current_user: User,
    ) -> SessionLogResponse:
        session = await self._get_owned_session(session_id, current_user)
        log = await self.sessions.get_log_by_id(session.id, log_id)
        if log is None:
            raise AppError(
                status_code=status.HTTP_404_NOT_FOUND,
                code="SESSION_LOG_NOT_FOUND",
                message="Session log not found",
            )

        fields = payload.model_fields_set
        if "order_index" in fields and payload.order_index is not None:
            log.order_index = payload.order_index
        if "set_number" in fields and payload.set_number is not None:
            log.set_number = payload.set_number
        if "reps_completed" in fields:
            log.reps_completed = payload.reps_completed
        if "weight_kg" in fields:
            log.weight_kg = payload.weight_kg
        if "rest_seconds" in fields:
            log.rest_seconds = payload.rest_seconds
        if "completed" in fields and payload.completed is not None:
            log.completed = payload.completed
        if "notes" in fields:
            log.notes = payload.notes.strip() if payload.notes else None

        await self.db.commit()
        self.db.expire_all()
        refreshed = await self.sessions.get_log_by_id(session_id, log_id)
        assert refreshed is not None
        return SessionLogResponse.model_validate(refreshed)

    async def delete_log(
        self,
        session_id: uuid.UUID,
        log_id: uuid.UUID,
        current_user: User,
    ) -> None:
        session = await self._get_owned_session(session_id, current_user)
        log = await self.sessions.get_log_by_id(session.id, log_id)
        if log is None:
            raise AppError(
                status_code=status.HTTP_404_NOT_FOUND,
                code="SESSION_LOG_NOT_FOUND",
                message="Session log not found",
            )
        log.soft_delete()
        await self.db.commit()

    async def delete_session(
        self,
        session_id: uuid.UUID,
        current_user: User,
    ) -> None:
        session = await self._get_owned_session(session_id, current_user)
        await self.sessions.soft_delete(session)
        await self.db.commit()

    async def _get_owned_session(
        self,
        session_id: uuid.UUID,
        current_user: User,
    ) -> WorkoutSession:
        session = await self.sessions.get_by_id(session_id)
        if session is None:
            raise AppError(
                status_code=status.HTTP_404_NOT_FOUND,
                code="WORKOUT_SESSION_NOT_FOUND",
                message="Workout session not found",
            )
        if session.user_id != current_user.id and current_user.role != UserRole.ADMIN:
            raise AppError(
                status_code=status.HTTP_403_FORBIDDEN,
                code="FORBIDDEN",
                message="You do not have permission to access this workout session",
            )
        return session

    async def _validate_exercises_exist(self, exercise_ids: set[uuid.UUID]) -> None:
        if not exercise_ids:
            return
        found_ids = await self.sessions.get_existing_exercise_ids(exercise_ids)
        missing = sorted(str(ex_id) for ex_id in exercise_ids - found_ids)
        if missing:
            raise AppError(
                status_code=status.HTTP_422_UNPROCESSABLE_CONTENT,
                code="EXERCISE_NOT_FOUND",
                message="One or more exercises do not exist",
                details=[{"missing_exercise_ids": missing}],
            )

    @staticmethod
    def _build_logs(inputs: list[SessionLogInput]) -> list[SessionLog]:
        return [
            SessionLog(
                workout_block_id=item.workout_block_id,
                exercise_id=item.exercise_id,
                order_index=item.order_index,
                set_number=item.set_number,
                reps_completed=item.reps_completed,
                weight_kg=item.weight_kg,
                rest_seconds=item.rest_seconds,
                completed=item.completed,
                notes=item.notes.strip() if item.notes else None,
            )
            for item in inputs
        ]

    @staticmethod
    def _build_logs_from_routine(routine: Routine) -> list[SessionLog]:
        logs: list[SessionLog] = []
        order_idx = 0
        for block in routine.blocks:
            rest_seconds = (
                int(block.timing_config["rest_seconds"])
                if block.timing_protocol
                in (TimingProtocol.FIXED_REST, TimingProtocol.TABATA)
                and isinstance(block.timing_config, dict)
                and "rest_seconds" in block.timing_config
                else None
            )
            for ex in block.exercises:
                if ex.set_details:
                    for set_idx, detail in enumerate(ex.set_details, start=1):
                        raw_w = detail.get("weight_kg")
                        logs.append(
                            SessionLog(
                                workout_block_id=block.id,
                                exercise_id=ex.exercise_id,
                                order_index=order_idx,
                                set_number=set_idx,
                                reps_completed=detail.get("reps"),
                                weight_kg=(
                                    Decimal(str(raw_w)) if raw_w is not None else None
                                ),
                                rest_seconds=rest_seconds,
                                completed=False,
                            )
                        )
                else:
                    for set_idx in range(1, max(1, ex.sets) + 1):
                        logs.append(
                            SessionLog(
                                workout_block_id=block.id,
                                exercise_id=ex.exercise_id,
                                order_index=order_idx,
                                set_number=set_idx,
                                reps_completed=ex.reps,
                                weight_kg=ex.weight_kg,
                                rest_seconds=rest_seconds,
                                completed=False,
                            )
                        )
                order_idx += 1
        return logs
