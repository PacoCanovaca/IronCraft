import uuid
from datetime import datetime
from decimal import Decimal
from enum import StrEnum
from typing import TYPE_CHECKING

from sqlalchemy import Boolean, DateTime, Enum, ForeignKey, Integer, Numeric, String, Text
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.models.base import Base, BaseModelMixin, utc_now

if TYPE_CHECKING:
    from app.models.exercise import Exercise
    from app.models.trainer import Client, ClientGroup


class WorkoutSessionStatus(StrEnum):
    IN_PROGRESS = "in_progress"
    COMPLETED = "completed"
    CANCELLED = "cancelled"


class SessionMode(StrEnum):
    NORMAL = "normal"
    PERSONAL_TRAINING = "personal_training"
    GROUP_TRAINING = "group_training"


class WorkoutSession(BaseModelMixin, Base):
    __tablename__ = "workout_sessions"

    user_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"),
        index=True,
        nullable=False,
    )
    routine_id: Mapped[uuid.UUID | None] = mapped_column(
        ForeignKey("routines.id", ondelete="SET NULL"),
        index=True,
        nullable=True,
    )
    session_mode: Mapped[SessionMode] = mapped_column(
        Enum(
            SessionMode,
            name="session_mode",
            values_callable=lambda enum_cls: [member.value for member in enum_cls],
        ),
        default=SessionMode.NORMAL,
        server_default=SessionMode.NORMAL.value,
        nullable=False,
    )
    client_id: Mapped[uuid.UUID | None] = mapped_column(
        ForeignKey("clients.id", ondelete="SET NULL"),
        index=True,
        nullable=True,
    )
    group_id: Mapped[uuid.UUID | None] = mapped_column(
        ForeignKey("client_groups.id", ondelete="SET NULL"),
        index=True,
        nullable=True,
    )
    name: Mapped[str] = mapped_column(String(120), nullable=False)
    status: Mapped[WorkoutSessionStatus] = mapped_column(
        Enum(
            WorkoutSessionStatus,
            name="workout_session_status",
            values_callable=lambda enum_cls: [member.value for member in enum_cls],
        ),
        default=WorkoutSessionStatus.IN_PROGRESS,
        nullable=False,
    )
    started_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True),
        default=utc_now,
        nullable=False,
    )
    completed_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True),
        nullable=True,
    )
    duration_seconds: Mapped[int | None] = mapped_column(Integer, nullable=True)
    notes: Mapped[str | None] = mapped_column(Text, nullable=True)

    logs: Mapped[list["SessionLog"]] = relationship(
        back_populates="session",
        order_by="(SessionLog.order_index, SessionLog.set_number)",
        cascade="all, delete-orphan",
    )
    client: Mapped["Client | None"] = relationship()
    group: Mapped["ClientGroup | None"] = relationship()


class SessionLog(BaseModelMixin, Base):
    __tablename__ = "session_logs"

    session_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("workout_sessions.id", ondelete="CASCADE"),
        index=True,
        nullable=False,
    )
    workout_block_id: Mapped[uuid.UUID | None] = mapped_column(
        ForeignKey("workout_blocks.id", ondelete="SET NULL"),
        index=True,
        nullable=True,
    )
    exercise_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("exercises.id", ondelete="RESTRICT"),
        index=True,
        nullable=False,
    )
    order_index: Mapped[int] = mapped_column(Integer, nullable=False, default=0)
    set_number: Mapped[int] = mapped_column(Integer, nullable=False, default=1)
    reps_completed: Mapped[int | None] = mapped_column(Integer, nullable=True)
    weight_kg: Mapped[Decimal | None] = mapped_column(Numeric(6, 2), nullable=True)
    rest_seconds: Mapped[int | None] = mapped_column(Integer, nullable=True)
    completed: Mapped[bool] = mapped_column(Boolean, nullable=False, default=False)
    notes: Mapped[str | None] = mapped_column(String(255), nullable=True)

    session: Mapped[WorkoutSession] = relationship(back_populates="logs")
    exercise: Mapped["Exercise"] = relationship()
