import uuid
from datetime import datetime
from decimal import Decimal

from pydantic import BaseModel, ConfigDict, Field, model_validator

from app.models.workout_session import SessionMode, WorkoutSessionStatus
from app.schemas.routine import ExerciseSummaryResponse
from app.schemas.trainer import ClientGroupSummaryResponse, ClientSummaryResponse


class SessionLogInput(BaseModel):
    workout_block_id: uuid.UUID | None = None
    exercise_id: uuid.UUID
    order_index: int = Field(default=0, ge=0)
    set_number: int = Field(default=1, ge=1, le=100)
    reps_completed: int | None = Field(default=None, ge=0, le=1000)
    weight_kg: Decimal | None = Field(default=None, ge=0, le=1000)
    rest_seconds: int | None = Field(default=None, ge=0, le=3600)
    completed: bool = False
    notes: str | None = Field(default=None, max_length=255)


class SessionLogUpdateRequest(BaseModel):
    order_index: int | None = Field(default=None, ge=0)
    set_number: int | None = Field(default=None, ge=1, le=100)
    reps_completed: int | None = Field(default=None, ge=0, le=1000)
    weight_kg: Decimal | None = Field(default=None, ge=0, le=1000)
    rest_seconds: int | None = Field(default=None, ge=0, le=3600)
    completed: bool | None = None
    notes: str | None = Field(default=None, max_length=255)


class WorkoutSessionCreateRequest(BaseModel):
    routine_id: uuid.UUID | None = None
    name: str | None = Field(default=None, min_length=1, max_length=120)
    session_mode: SessionMode = SessionMode.NORMAL
    client_id: uuid.UUID | None = None
    group_id: uuid.UUID | None = None
    status: WorkoutSessionStatus = WorkoutSessionStatus.IN_PROGRESS
    started_at: datetime | None = None
    duration_seconds: int | None = Field(default=None, ge=0, le=86400)
    notes: str | None = Field(default=None, max_length=1000)
    logs: list[SessionLogInput] | None = None

    @model_validator(mode="after")
    def validate_session_request(self) -> "WorkoutSessionCreateRequest":
        if self.routine_id is None and (self.name is None or not self.name.strip()):
            raise ValueError("Either routine_id or name must be provided")
        if self.session_mode == SessionMode.NORMAL:
            if self.client_id is not None or self.group_id is not None:
                raise ValueError(
                    "client_id and group_id must not be set when session_mode is normal"
                )
        elif self.session_mode == SessionMode.PERSONAL_TRAINING:
            if self.client_id is None:
                raise ValueError("client_id is required when session_mode is personal_training")
            if self.group_id is not None:
                raise ValueError("group_id must not be set when session_mode is personal_training")
        elif self.session_mode == SessionMode.GROUP_TRAINING:
            if self.group_id is None:
                raise ValueError("group_id is required when session_mode is group_training")
            if self.client_id is not None:
                raise ValueError("client_id must not be set when session_mode is group_training")
        return self


class WorkoutSessionUpdateRequest(BaseModel):
    name: str | None = Field(default=None, min_length=1, max_length=120)
    status: WorkoutSessionStatus | None = None
    duration_seconds: int | None = Field(default=None, ge=0, le=86400)
    notes: str | None = Field(default=None, max_length=1000)
    logs: list[SessionLogInput] | None = None


class SessionLogResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: uuid.UUID
    session_id: uuid.UUID
    workout_block_id: uuid.UUID | None
    exercise_id: uuid.UUID
    order_index: int
    set_number: int
    reps_completed: int | None
    weight_kg: Decimal | None
    rest_seconds: int | None
    completed: bool
    notes: str | None
    exercise: ExerciseSummaryResponse | None = None
    created_at: datetime
    updated_at: datetime


class WorkoutSessionResponse(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: uuid.UUID
    user_id: uuid.UUID
    routine_id: uuid.UUID | None
    session_mode: SessionMode
    client_id: uuid.UUID | None = None
    group_id: uuid.UUID | None = None
    client: ClientSummaryResponse | None = None
    group: ClientGroupSummaryResponse | None = None
    name: str
    status: WorkoutSessionStatus
    started_at: datetime
    completed_at: datetime | None
    duration_seconds: int | None
    notes: str | None
    logs: list[SessionLogResponse] = Field(default_factory=list)
    created_at: datetime
    updated_at: datetime
