import asyncio
import time
import uuid
from datetime import UTC

import httpx
import pytest
from pydantic import ValidationError
from sqlalchemy import String
from sqlalchemy.orm import Mapped, mapped_column

from app.core.config import Settings
from app.main import app
from app.models.base import Base, BaseModelMixin, generate_uuid7


class _DummyItem(BaseModelMixin, Base):
    __tablename__ = "_dummy_items"
    name: Mapped[str] = mapped_column(String(50))


def test_health_endpoint_contract() -> None:
    async def _call() -> httpx.Response:
        transport = httpx.ASGITransport(app=app)
        async with httpx.AsyncClient(transport=transport, base_url="http://test") as client:
            return await client.get("/api/v1/health")

    response = asyncio.run(_call())

    assert response.status_code == 200
    body = response.json()
    assert body["data"]["status"] == "ok"
    assert "environment" in body["data"]
    assert body["meta"] == {}


def test_settings_reject_wildcard_cors() -> None:
    with pytest.raises(ValidationError):
        Settings(cors_origins=["*"])


def test_uuid7_version_and_monotonic_ms() -> None:
    first = generate_uuid7()
    time.sleep(0.002)
    second = generate_uuid7()

    assert isinstance(first, uuid.UUID)
    assert first.version == 7
    assert second.version == 7
    assert first.int < second.int


def test_base_model_mixin_columns_and_soft_delete() -> None:
    columns = _DummyItem.__table__.columns
    assert {"id", "created_at", "updated_at", "deleted_at"}.issubset(columns.keys())
    assert columns["created_at"].type.timezone is True
    assert columns["updated_at"].type.timezone is True
    assert columns["deleted_at"].type.timezone is True
    assert columns["deleted_at"].nullable is True

    item = _DummyItem(name="bench")
    assert item.is_deleted is False
    item.soft_delete()
    assert item.is_deleted is True
    assert item.deleted_at is not None
    assert item.deleted_at.tzinfo == UTC
