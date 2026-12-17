import uuid

from fastapi import status
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.exceptions import AppError
from app.models.routine import BlockExercise, Routine, WorkoutBlock
from app.models.user import User
from app.repositories.routine_repository import RoutineRepository
from app.schemas.routine import (
    RoutineCreateRequest,
    RoutineResponse,
    RoutineUpdateRequest,
    WorkoutBlockInput,
)


class RoutineService:
    def __init__(self, db: AsyncSession) -> None:
        self.db = db
        self.routines = RoutineRepository(db)

    async def list_routines(self, current_user: User) -> list[RoutineResponse]:
        items = await self.routines.list_by_user(current_user.id)
        return [RoutineResponse.model_validate(item) for item in items]

    async def get_routine(
        self,
        routine_id: uuid.UUID,
        current_user: User,
    ) -> RoutineResponse:
        routine = await self._get_owned_routine(routine_id, current_user)
        return RoutineResponse.model_validate(routine)

    async def create_routine(
        self,
        payload: RoutineCreateRequest,
        current_user: User,
    ) -> RoutineResponse:
        await self._validate_exercises_exist(payload.blocks)
        routine = Routine(
            user_id=current_user.id,
            name=payload.name.strip(),
            description=payload.description.strip() if payload.description else None,
            blocks=self._build_blocks(payload.blocks),
        )
        await self.routines.create(routine)
        created_id = routine.id
        await self.db.commit()
        self.db.expire_all()
        refreshed = await self.routines.get_by_id(created_id)
        assert refreshed is not None
        return RoutineResponse.model_validate(refreshed)

    async def update_routine(
        self,
        routine_id: uuid.UUID,
        payload: RoutineUpdateRequest,
        current_user: User,
    ) -> RoutineResponse:
        routine = await self._get_owned_routine(routine_id, current_user)

        if payload.name is not None:
            routine.name = payload.name.strip()
        if "description" in payload.model_fields_set:
            routine.description = payload.description.strip() if payload.description else None
        if payload.blocks is not None:
            await self._validate_exercises_exist(payload.blocks)
            for existing in routine.blocks:
                if not existing.is_deleted:
                    existing.soft_delete()
                for item in existing.exercises:
                    if not item.is_deleted:
                        item.soft_delete()
            routine.blocks.extend(self._build_blocks(payload.blocks))

        await self.db.commit()
        self.db.expire_all()
        refreshed = await self.routines.get_by_id(routine_id)
        assert refreshed is not None
        return RoutineResponse.model_validate(refreshed)

    async def delete_routine(
        self,
        routine_id: uuid.UUID,
        current_user: User,
    ) -> None:
        routine = await self._get_owned_routine(routine_id, current_user)
        await self.routines.soft_delete(routine)
        await self.db.commit()

    async def _get_owned_routine(
        self,
        routine_id: uuid.UUID,
        current_user: User,
    ) -> Routine:
        routine = await self.routines.get_by_id(routine_id)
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
                message="You do not have permission to access this routine",
            )
        return routine

    async def _validate_exercises_exist(
        self,
        blocks: list[WorkoutBlockInput],
    ) -> None:
        requested_ids = {ex.exercise_id for block in blocks for ex in block.exercises}
        if not requested_ids:
            return
        found_ids = await self.routines.get_existing_exercise_ids(requested_ids)
        missing = sorted(str(ex_id) for ex_id in requested_ids - found_ids)
        if missing:
            raise AppError(
                status_code=status.HTTP_422_UNPROCESSABLE_CONTENT,
                code="EXERCISE_NOT_FOUND",
                message="One or more exercises do not exist",
                details=[{"missing_exercise_ids": missing}],
            )

    @staticmethod
    def _build_blocks(inputs: list[WorkoutBlockInput]) -> list[WorkoutBlock]:
        return [
            WorkoutBlock(
                order_index=item.order_index if item.order_index else idx,
                name=item.name.strip() if item.name else None,
                grouping_type=item.grouping_type,
                timing_protocol=item.timing_protocol,
                timing_config=item.timing_config,
                exercises=[
                    BlockExercise(
                        exercise_id=ex.exercise_id,
                        order_index=ex.order_index if ex.order_index else ex_idx,
                        sets=ex.sets,
                        reps=ex.reps,
                        weight_kg=ex.weight_kg,
                        set_details=(
                            [
                                {
                                    "reps": item_set.reps,
                                    "weight_kg": (
                                        float(item_set.weight_kg)
                                        if item_set.weight_kg is not None
                                        else None
                                    ),
                                }
                                for item_set in ex.set_details
                            ]
                            if ex.set_details is not None
                            else None
                        ),
                        notes=ex.notes.strip() if ex.notes else None,
                    )
                    for ex_idx, ex in enumerate(item.exercises)
                ],
            )
            for idx, item in enumerate(inputs)
        ]
