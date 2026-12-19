import logging
from datetime import UTC, datetime, timedelta

from fastapi import status
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import settings
from app.core.exceptions import AppError
from app.core.security import (
    create_access_token,
    generate_refresh_token,
    hash_password,
    hash_refresh_token,
    verify_password,
)
from app.models.password_reset_token import PasswordResetToken
from app.models.refresh_token import RefreshToken
from app.models.user import User, UserRole
from app.repositories.password_reset_token_repository import PasswordResetTokenRepository
from app.repositories.refresh_token_repository import RefreshTokenRepository
from app.repositories.user_repository import UserRepository
from app.schemas.auth import (
    AuthResponse,
    ChangePasswordRequest,
    LoginRequest,
    RegisterRequest,
    TokenPairResponse,
    UpdateProfileRequest,
    UserResponse,
)

logger = logging.getLogger(__name__)


class AuthService:
    def __init__(self, db: AsyncSession) -> None:
        self.db = db
        self.users = UserRepository(db)
        self.refresh_tokens = RefreshTokenRepository(db)
        self.reset_tokens = PasswordResetTokenRepository(db)

    async def register(self, payload: RegisterRequest) -> AuthResponse:
        email = payload.email.strip().lower()
        existing = await self.users.get_by_email(email)
        if existing is not None:
            raise AppError(
                status_code=status.HTTP_409_CONFLICT,
                code="EMAIL_ALREADY_EXISTS",
                message="An account with this email already exists",
            )

        user = User(
            email=email,
            hashed_password=hash_password(payload.password),
            full_name=payload.full_name.strip() if payload.full_name else None,
            role=UserRole.USER,
            is_active=True,
        )
        user = await self.users.create(user)
        tokens = await self._issue_tokens(user)
        await self.db.commit()
        return AuthResponse(user=UserResponse.model_validate(user), tokens=tokens)

    async def login(self, payload: LoginRequest) -> AuthResponse:
        email = payload.email.strip().lower()
        user = await self.users.get_by_email(email)
        if user is None or not verify_password(payload.password, user.hashed_password):
            raise AppError(
                status_code=status.HTTP_401_UNAUTHORIZED,
                code="INVALID_CREDENTIALS",
                message="Invalid email or password",
            )
        if not user.is_active:
            raise AppError(
                status_code=status.HTTP_403_FORBIDDEN,
                code="USER_INACTIVE",
                message="User account is inactive",
            )

        tokens = await self._issue_tokens(user)
        await self.db.commit()
        return AuthResponse(user=UserResponse.model_validate(user), tokens=tokens)

    async def refresh(self, raw_refresh_token: str) -> TokenPairResponse:
        token_hash = hash_refresh_token(raw_refresh_token)
        stored = await self.refresh_tokens.get_by_hash(token_hash)
        now = datetime.now(UTC)

        if stored is None or stored.revoked_at is not None or stored.expires_at <= now:
            raise AppError(
                status_code=status.HTTP_401_UNAUTHORIZED,
                code="INVALID_REFRESH_TOKEN",
                message="Refresh token is invalid or expired",
            )

        user = await self.users.get_by_id(stored.user_id)
        if user is None or not user.is_active:
            raise AppError(
                status_code=status.HTTP_401_UNAUTHORIZED,
                code="INVALID_REFRESH_TOKEN",
                message="User account is unavailable",
            )

        await self.refresh_tokens.revoke(stored)
        tokens = await self._issue_tokens(user)
        await self.db.commit()
        return tokens

    async def request_password_reset(self, email: str) -> str | None:
        normalized = email.strip().lower()
        user = await self.users.get_by_email(normalized)
        if user is None or not user.is_active:
            return None

        raw_token = generate_refresh_token()
        record = PasswordResetToken(
            user_id=user.id,
            token_hash=hash_refresh_token(raw_token),
            expires_at=datetime.now(UTC)
            + timedelta(minutes=settings.password_reset_expire_minutes),
        )
        await self.reset_tokens.create(record)
        await self.db.commit()

        reset_url = f"{settings.frontend_base_url.rstrip('/')}/#/reset-password?token={raw_token}"
        # shortcut: logs reset link in dev instead of emailing, wire SMTP/Resend for prod
        logger.info("Password reset link for %s: %s", normalized, reset_url)
        return reset_url if settings.app_env != "production" else None

    async def reset_password(self, *, token: str, new_password: str) -> None:
        stored = await self.reset_tokens.get_by_hash(hash_refresh_token(token))
        now = datetime.now(UTC)

        if stored is None or stored.used_at is not None or stored.expires_at <= now:
            raise AppError(
                status_code=status.HTTP_400_BAD_REQUEST,
                code="INVALID_RESET_TOKEN",
                message="Password reset link is invalid or has expired",
            )

        user = await self.users.get_by_id(stored.user_id)
        if user is None or not user.is_active:
            raise AppError(
                status_code=status.HTTP_400_BAD_REQUEST,
                code="INVALID_RESET_TOKEN",
                message="User account is unavailable",
            )

        user.hashed_password = hash_password(new_password)
        await self.reset_tokens.mark_used(stored)
        await self.refresh_tokens.revoke_all_for_user(user.id)
        await self.db.commit()

    async def logout(
        self,
        current_user: User,
        refresh_token: str | None = None,
    ) -> None:
        if refresh_token:
            stored = await self.refresh_tokens.get_by_hash(
                hash_refresh_token(refresh_token)
            )
            if stored is not None and stored.user_id == current_user.id:
                await self.refresh_tokens.revoke(stored)
        else:
            await self.refresh_tokens.revoke_all_for_user(current_user.id)
        await self.db.commit()

    async def update_profile(
        self,
        current_user: User,
        payload: UpdateProfileRequest,
    ) -> UserResponse:
        if payload.email is not None:
            normalized_email = payload.email.strip().lower()
            if normalized_email != current_user.email:
                existing = await self.users.get_by_email(normalized_email)
                if existing is not None and existing.id != current_user.id:
                    raise AppError(
                        status_code=status.HTTP_409_CONFLICT,
                        code="EMAIL_ALREADY_EXISTS",
                        message="An account with this email already exists",
                    )
                current_user.email = normalized_email

        if "full_name" in payload.model_fields_set:
            trimmed = payload.full_name.strip() if payload.full_name else ""
            current_user.full_name = trimmed if trimmed else None

        await self.db.commit()
        await self.db.refresh(current_user)
        return UserResponse.model_validate(current_user)

    async def change_password(
        self,
        current_user: User,
        payload: ChangePasswordRequest,
    ) -> None:
        if not verify_password(payload.current_password, current_user.hashed_password):
            raise AppError(
                status_code=status.HTTP_400_BAD_REQUEST,
                code="INVALID_CURRENT_PASSWORD",
                message="Current password is incorrect",
            )
        current_user.hashed_password = hash_password(payload.new_password)
        await self.refresh_tokens.revoke_all_for_user(current_user.id)
        await self.db.commit()

    async def _issue_tokens(self, user: User) -> TokenPairResponse:
        access_token = create_access_token(
            user_id=user.id,
            role=user.role,
            hashed_password=user.hashed_password,
        )
        raw_refresh = generate_refresh_token()
        refresh_record = RefreshToken(
            user_id=user.id,
            token_hash=hash_refresh_token(raw_refresh),
            expires_at=datetime.now(UTC) + timedelta(days=settings.refresh_token_expire_days),
        )
        await self.refresh_tokens.create(refresh_record)
        return TokenPairResponse(
            access_token=access_token,
            refresh_token=raw_refresh,
            expires_in=settings.access_token_expire_minutes * 60,
        )
