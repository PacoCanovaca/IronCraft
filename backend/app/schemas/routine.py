import uuid
from datetime import datetime
from decimal import Decimal
from typing import Any

from pydantic import BaseModel, ConfigDict, Field, model_validator

from app.models.exercise import EquipmentType, MuscleGroup
from app.models.routine import GroupingType, TimingProtocol


class FixedRestConfig(BaseModel):
    model_config = ConfigDict(extra="forbid")
    rest_seconds: int = Field(ge=0, le=3600)


class EmomConfig(BaseModel):
    model_config = ConfigDict(extra="forbid")
    interval_seconds: int = Field(ge=10, le=600)
    total_minutes: int = Field(ge=1, le=180)


class AmrapConfig(BaseModel):
    model_config = ConfigDict(extra="forbid")
    duration_seconds: int = Field(ge=30, le=7200)


class TabataConfig(BaseModel):
    model_config = ConfigDict(extra="forbid")
    work_seconds: int = Field(ge=5, le=300)
    rest_seconds: int = Field(ge=5, le=300)
    rounds: int = Field(ge=1, le=50)


class ForTimeConfig(BaseModel):
    model_config = ConfigDict(extra="forbid")
    time_cap_seconds: int = Field(ge=30, le=7200)


_PROTOCOL_CONFIG_MODELS: dict[TimingProtocol, type[BaseModel]] = {
    TimingProtocol.FIXED_REST: FixedRestConfig,
    TimingProtocol.EMOM: EmomConfig,
    TimingProtocol.AMRAP: AmrapConfig,
    TimingProtocol.TABATA: TabataConfig,
    TimingProtocol.FOR_TIME: ForTimeConfig,
}


class SetDetailItem(BaseModel):
    model_config = ConfigDict(extra="forbid")

    reps: int | None = Field(default=None, ge=1, le=1000)
    weight_kg: Decimal | None = Field(default=None, ge=0, le=1000)


class BlockExerciseInput(BaseModel):
    exercise_id: uuid.UUID
    order_index: int = Field(default=0, ge=0)
    sets: int = Field(default=1, ge=1, le=50)
    reps: int | None = Field(default=None, ge=1, le=1000)
    weight_kg: Decimal | None = Field(default=None, ge=0, le=1000)
    set_details: list[SetDetailItem] | None = Field(default=None, min_length=1, max_length=50)
    notes: str | None = Field(default=None, max_length=255)

    @model_validator(mode="after")
    def sync_set_details(self) -> "BlockExerciseInput":
        if self.set_details is not None:
            self.sets = len(self.set_details)
            if self.reps is None:
                self.reps = self.set_details[0].reps
            if self.weight_kg is None:
                self.weight_kg = self.set_details[0].weight_kg
        return self


class WorkoutBlockInput(BaseModel):
    name: str | None = Field(default=None, max_length=120)
    order_index: int = Field(default=0, ge=0)
    grouping_type: GroupingType
    timing_protocol: TimingProtocol
    timing_config: dict[str, Any]
    exercises: list[BlockExerciseInput] = Field(default_factory=list)

    @model_validator(mode="after")
    def validate_timing_config_for_protocol(self) -> "WorkoutBlockInput":
        schema = _PROTOCOL_CONFIG_MODELS[self.timing_protocol]
        validated = schema.model_validate(self.timing_config)
        self.timing_config = validated.model_dump()

        max_sets: int | None = None
        if self.timing_protocol == TimingProtocol.EMOM:
            interval = int(self.timing_config["interval_seconds"])
            total_minutes = int(self.timing_config["total_minutes"])
            max_sets = max(1, (total_minutes * 60) // interval)
        elif self.timing_protocol == TimingProtocol.TABATA:
            max_sets = int(self.timing_config["rounds"])

        if max_sets is not None:
            assigned_sets = sum(ex.sets for ex in self.exercises)
            if assigned_sets > max_sets:
                raise ValueError(
                    f"Total sets across exercises ({assigned_sets}) cannot exceed "
                    f"protocol limit ({max_sets}) for {self.timing_protocol.value}"
                )
        return self


class RoutineCreateRequest(BaseModel):
    name: str = Field(min_length=1, max_length=120)
    description: str | None = Field(default=None, max_length=1000)
    blocks: list[WorkoutBlockInput] = Field(default_factory=list)


class RoutineUpdateRequest(BaseModel):
    name: str | None = Field(default=None, min_length=1, max_length=120)
    description: str | None = Field(default=None, max_length=1000)
    blocks: list[WorkoutBlockInput] | None = None


class ExerciseSummaryResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: uuid.UUID
    slug: str
    name: str
    muscle_group: MuscleGroup
    equipment: EquipmentType
    animation_url: str | None


class BlockExerciseResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: uuid.UUID
    exercise_id: uuid.UUID
    order_index: int
    sets: int
    reps: int | None
    weight_kg: Decimal | None
    set_details: list[SetDetailItem] | None = None
    notes: str | None
    exercise: ExerciseSummaryResponse | None = None
    created_at: datetime


class WorkoutBlockResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: uuid.UUID
    order_index: int
    name: str | None
    grouping_type: GroupingType
    timing_protocol: TimingProtocol
    timing_config: dict[str, Any]
    exercises: list[BlockExerciseResponse] = Field(default_factory=list)
    created_at: datetime


class RoutineResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: uuid.UUID
    user_id: uuid.UUID
    name: str
    description: str | None
    blocks: list[WorkoutBlockResponse]
    created_at: datetime
    updated_at: datetime
