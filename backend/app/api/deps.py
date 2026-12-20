import uuid
from collections.abc import Callable, Coroutine
from typing import Annotated, Any

import jwt
from fastapi import Depends, status
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.database import get_db
from app.core.exceptions import AppError
from app.core.security import decode_access_token, password_fingerprint
from app.models.user import User, UserRole
from app.repositories.user_repository import UserRepository
from app.services.auth_service import AuthService
from app.services.dashboard_service import DashboardService
from app.services.exercise_service import ExerciseService
from app.services.routine_service import RoutineService
from app.services.trainer_service import TrainerService
from app.services.workout_session_service import WorkoutSessionService

bearer_scheme = HTTPBearer(auto_error=False)


def get_auth_service(db: Annotated[AsyncSession, Depends(get_db)]) -> AuthService:
    return AuthService(db)


def get_exercise_service(db: Annotated[AsyncSession, Depends(get_db)]) -> ExerciseService:
    return ExerciseService(db)


def get_routine_service(db: Annotated[AsyncSession, Depends(get_db)]) -> RoutineService:
    return RoutineService(db)


def get_workout_session_service(
    db: Annotated[AsyncSession, Depends(get_db)],
) -> WorkoutSessionService:
    return WorkoutSessionService(db)


def get_dashboard_service(
    db: Annotated[AsyncSession, Depends(get_db)],
) -> DashboardService:
    return DashboardService(db)


def get_trainer_service(
    db: Annotated[AsyncSession, Depends(get_db)],
) -> TrainerService:
    return TrainerService(db)


async def get_current_user(
    credentials: Annotated[HTTPAuthorizationCredentials | None, Depends(bearer_scheme)],
    db: Annotated[AsyncSession, Depends(get_db)],
) -> User:
    if credentials is None or credentials.scheme.lower() != "bearer":
        raise AppError(
            status_code=status.HTTP_401_UNAUTHORIZED,
            code="UNAUTHORIZED",
            message="Missing or invalid authorization header",
        )

    try:
        payload = decode_access_token(credentials.credentials)
        user_id = uuid.UUID(str(payload["sub"]))
    except (jwt.PyJWTError, ValueError) as exc:
        raise AppError(
            status_code=status.HTTP_401_UNAUTHORIZED,
            code="INVALID_TOKEN",
            message="Access token is invalid or expired",
        ) from exc

    user = await UserRepository(db).get_by_id(user_id)
    if user is None or not user.is_active:
        raise AppError(
            status_code=status.HTTP_401_UNAUTHORIZED,
            code="UNAUTHORIZED",
            message="User account is unavailable",
        )
    if payload.get("pwd") != password_fingerprint(user.hashed_password):
        raise AppError(
            status_code=status.HTTP_401_UNAUTHORIZED,
            code="INVALID_TOKEN",
            message="Session has been revoked due to a password change",
        )
    return user


def require_roles(
    *allowed_roles: UserRole,
) -> Callable[..., Coroutine[Any, Any, User]]:
    async def _role_guard(
        current_user: Annotated[User, Depends(get_current_user)],
    ) -> User:
        if current_user.role not in allowed_roles:
            raise AppError(
                status_code=status.HTTP_403_FORBIDDEN,
                code="FORBIDDEN",
                message="Insufficient permissions for this resource",
            )
        return current_user

    return _role_guard
