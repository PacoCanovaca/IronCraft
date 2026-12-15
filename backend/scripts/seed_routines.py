"""Idempotently seed 3 diverse sample routines for all active users.

Run from /backend:
    uv run python -m scripts.seed_routines
"""

from __future__ import annotations

import asyncio
from decimal import Decimal

from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.database import AsyncSessionLocal, engine
from app.models.exercise import Exercise
from app.models.routine import (
    BlockExercise,
    GroupingType,
    Routine,
    TimingProtocol,
    WorkoutBlock,
)
from app.models.user import User

SAMPLE_ROUTINES = [
    {
        "name": "Upper Power & Conditioning",
        "description": "Heavy horizontal push/pull paired with vertical EMOM and Tabata finisher.",
        "blocks": [
            {
                "order_index": 0,
                "name": "Primary Strength",
                "grouping_type": GroupingType.STRAIGHT_SET,
                "timing_protocol": TimingProtocol.FIXED_REST,
                "timing_config": {"rest_seconds": 90},
                "exercises": [
                    {
                        "slug": "barbell-bench-press",
                        "sets": 4,
                        "reps": 6,
                        "weight_kg": Decimal("85.00"),
                    },
                    {
                        "slug": "bent-over-barbell-row",
                        "sets": 4,
                        "reps": 8,
                        "weight_kg": Decimal("75.00"),
                    },
                ],
            },
            {
                "order_index": 1,
                "name": "Bodyweight Superset",
                "grouping_type": GroupingType.SUPERSET,
                "timing_protocol": TimingProtocol.EMOM,
                "timing_config": {"interval_seconds": 60, "total_minutes": 10},
                "exercises": [
                    {"slug": "pull-up", "sets": 3, "reps": 10, "weight_kg": None},
                    {
                        "slug": "parallel-bar-dips",
                        "sets": 3,
                        "reps": 12,
                        "weight_kg": None,
                    },
                ],
            },
            {
                "order_index": 2,
                "name": "Core & Posture Finisher",
                "grouping_type": GroupingType.CIRCUIT,
                "timing_protocol": TimingProtocol.TABATA,
                "timing_config": {"work_seconds": 20, "rest_seconds": 10, "rounds": 8},
                "exercises": [
                    {
                        "slug": "cable-face-pull",
                        "sets": 4,
                        "reps": 15,
                        "weight_kg": Decimal("22.50"),
                    },
                    {
                        "slug": "hanging-leg-raise",
                        "sets": 4,
                        "reps": 12,
                        "weight_kg": None,
                    },
                ],
            },
        ],
    },
    {
        "name": "Lower Hypertrophy Engine",
        "description": "Quad and posterior-chain volume with controlled rest intervals.",
        "blocks": [
            {
                "order_index": 0,
                "name": "Compound Legs",
                "grouping_type": GroupingType.STRAIGHT_SET,
                "timing_protocol": TimingProtocol.FIXED_REST,
                "timing_config": {"rest_seconds": 120},
                "exercises": [
                    {
                        "slug": "barbell-back-squat",
                        "sets": 4,
                        "reps": 8,
                        "weight_kg": Decimal("100.00"),
                    },
                    {
                        "slug": "romanian-deadlift",
                        "sets": 3,
                        "reps": 10,
                        "weight_kg": Decimal("80.00"),
                    },
                ],
            },
            {
                "order_index": 1,
                "name": "Machine Isolation Pair",
                "grouping_type": GroupingType.SUPERSET,
                "timing_protocol": TimingProtocol.FIXED_REST,
                "timing_config": {"rest_seconds": 60},
                "exercises": [
                    {
                        "slug": "leg-extension",
                        "sets": 3,
                        "reps": 15,
                        "weight_kg": Decimal("45.00"),
                    },
                    {
                        "slug": "seated-leg-curl",
                        "sets": 3,
                        "reps": 15,
                        "weight_kg": Decimal("40.00"),
                    },
                ],
            },
            {
                "order_index": 2,
                "name": "Calves Burnout",
                "grouping_type": GroupingType.STRAIGHT_SET,
                "timing_protocol": TimingProtocol.FIXED_REST,
                "timing_config": {"rest_seconds": 45},
                "exercises": [
                    {
                        "slug": "standing-calf-raise",
                        "sets": 4,
                        "reps": 15,
                        "weight_kg": Decimal("60.00"),
                    },
                ],
            },
        ],
    },
    {
        "name": "Full-Body Metcon Gauntlet",
        "description": "High-output AMRAP circuit followed by a timed arms sprint.",
        "blocks": [
            {
                "order_index": 0,
                "name": "12-Min AMRAP Circuit",
                "grouping_type": GroupingType.CIRCUIT,
                "timing_protocol": TimingProtocol.AMRAP,
                "timing_config": {"duration_seconds": 720},
                "exercises": [
                    {
                        "slug": "kettlebell-swing",
                        "sets": 3,
                        "reps": 15,
                        "weight_kg": Decimal("24.00"),
                    },
                    {
                        "slug": "bulgarian-split-squat",
                        "sets": 3,
                        "reps": 10,
                        "weight_kg": Decimal("20.00"),
                    },
                    {
                        "slug": "standing-overhead-press",
                        "sets": 3,
                        "reps": 8,
                        "weight_kg": Decimal("50.00"),
                    },
                ],
            },
            {
                "order_index": 1,
                "name": "Arms For Time",
                "grouping_type": GroupingType.SUPERSET,
                "timing_protocol": TimingProtocol.FOR_TIME,
                "timing_config": {"time_cap_seconds": 900},
                "exercises": [
                    {
                        "slug": "barbell-bicep-curl",
                        "sets": 3,
                        "reps": 12,
                        "weight_kg": Decimal("35.00"),
                    },
                    {
                        "slug": "cable-tricep-pushdown",
                        "sets": 3,
                        "reps": 12,
                        "weight_kg": Decimal("30.00"),
                    },
                ],
            },
        ],
    },
]


async def seed_routines(session: AsyncSession) -> int:
    exercises = (
        await session.execute(select(Exercise).where(Exercise.deleted_at.is_(None)))
    ).scalars().all()
    by_slug = {ex.slug: ex.id for ex in exercises}

    users = (
        await session.execute(
            select(User).where(User.deleted_at.is_(None), User.is_active.is_(True))
        )
    ).scalars().all()

    created = 0
    for user in users:
        existing_names = set(
            (
                await session.execute(
                    select(Routine.name).where(
                        Routine.user_id == user.id,
                        Routine.deleted_at.is_(None),
                    )
                )
            )
            .scalars()
            .all()
        )

        for spec in SAMPLE_ROUTINES:
            if spec["name"] in existing_names:
                continue

            blocks: list[WorkoutBlock] = []
            for b in spec["blocks"]:
                block_exercises = [
                    BlockExercise(
                        exercise_id=by_slug[ex["slug"]],
                        order_index=ex_idx,
                        sets=ex["sets"],
                        reps=ex["reps"],
                        weight_kg=ex["weight_kg"],
                    )
                    for ex_idx, ex in enumerate(b["exercises"])
                    if ex["slug"] in by_slug
                ]
                blocks.append(
                    WorkoutBlock(
                        order_index=b["order_index"],
                        name=b["name"],
                        grouping_type=b["grouping_type"],
                        timing_protocol=b["timing_protocol"],
                        timing_config=b["timing_config"],
                        exercises=block_exercises,
                    )
                )

            session.add(
                Routine(
                    user_id=user.id,
                    name=spec["name"],
                    description=spec["description"],
                    blocks=blocks,
                )
            )
            created += 1

    await session.commit()
    return created


async def main() -> None:
    try:
        async with AsyncSessionLocal() as session:
            created = await seed_routines(session)
            print(f"Sample routines seeded: {created} created.")
    finally:
        await engine.dispose()


if __name__ == "__main__":
    asyncio.run(main())
