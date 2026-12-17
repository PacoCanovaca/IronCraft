import uuid
from decimal import Decimal
from enum import StrEnum
from typing import TYPE_CHECKING, Any

from sqlalchemy import Enum, ForeignKey, Integer, Numeric, String, Text
from sqlalchemy.dialects.postgresql import JSONB
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.models.base import Base, BaseModelMixin

if TYPE_CHECKING:
    from app.models.exercise import Exercise


class GroupingType(StrEnum):
    STRAIGHT_SET = "straight_set"
    SUPERSET = "superset"
    CIRCUIT = "circuit"


class TimingProtocol(StrEnum):
    FIXED_REST = "fixed_rest"
    EMOM = "emom"
    AMRAP = "amrap"
    FOR_TIME = "for_time"
    TABATA = "tabata"


class Routine(BaseModelMixin, Base):
    __tablename__ = "routines"

    user_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"),
        index=True,
        nullable=False,
    )
    name: Mapped[str] = mapped_column(String(120), nullable=False)
    description: Mapped[str | None] = mapped_column(Text, nullable=True)

    blocks: Mapped[list["WorkoutBlock"]] = relationship(
        back_populates="routine",
        order_by="WorkoutBlock.order_index",
        cascade="all, delete-orphan",
    )


class WorkoutBlock(BaseModelMixin, Base):
    __tablename__ = "workout_blocks"

    routine_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("routines.id", ondelete="CASCADE"),
        index=True,
        nullable=False,
    )
    order_index: Mapped[int] = mapped_column(Integer, nullable=False, default=0)
    name: Mapped[str | None] = mapped_column(String(120), nullable=True)
    grouping_type: Mapped[GroupingType] = mapped_column(
        Enum(
            GroupingType,
            name="grouping_type",
            values_callable=lambda enum_cls: [member.value for member in enum_cls],
        ),
        nullable=False,
    )
    timing_protocol: Mapped[TimingProtocol] = mapped_column(
        Enum(
            TimingProtocol,
            name="timing_protocol",
            values_callable=lambda enum_cls: [member.value for member in enum_cls],
        ),
        nullable=False,
    )
    timing_config: Mapped[dict[str, Any]] = mapped_column(JSONB, nullable=False)

    routine: Mapped[Routine] = relationship(back_populates="blocks")
    exercises: Mapped[list["BlockExercise"]] = relationship(
        back_populates="block",
        order_by="BlockExercise.order_index",
        cascade="all, delete-orphan",
    )


class BlockExercise(BaseModelMixin, Base):
    __tablename__ = "block_exercises"

    block_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("workout_blocks.id", ondelete="CASCADE"),
        index=True,
        nullable=False,
    )
    exercise_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("exercises.id", ondelete="RESTRICT"),
        index=True,
        nullable=False,
    )
    order_index: Mapped[int] = mapped_column(Integer, nullable=False, default=0)
    sets: Mapped[int] = mapped_column(Integer, nullable=False, default=1)
    reps: Mapped[int | None] = mapped_column(Integer, nullable=True)
    weight_kg: Mapped[Decimal | None] = mapped_column(Numeric(6, 2), nullable=True)
    set_details: Mapped[list[dict[str, Any]] | None] = mapped_column(JSONB, nullable=True)
    notes: Mapped[str | None] = mapped_column(String(255), nullable=True)

    block: Mapped[WorkoutBlock] = relationship(back_populates="exercises")
    exercise: Mapped["Exercise"] = relationship()
