import uuid

from sqlalchemy import ForeignKey, String, Text
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.models.base import Base, BaseModelMixin


class Client(BaseModelMixin, Base):
    __tablename__ = "clients"

    trainer_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"),
        index=True,
        nullable=False,
    )
    name: Mapped[str] = mapped_column(String(120), nullable=False)
    email: Mapped[str | None] = mapped_column(String(255), nullable=True)
    notes: Mapped[str | None] = mapped_column(Text, nullable=True)


class ClientGroup(BaseModelMixin, Base):
    __tablename__ = "client_groups"

    trainer_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("users.id", ondelete="CASCADE"),
        index=True,
        nullable=False,
    )
    name: Mapped[str] = mapped_column(String(120), nullable=False)
    description: Mapped[str | None] = mapped_column(Text, nullable=True)

    members: Mapped[list["ClientGroupMember"]] = relationship(
        back_populates="group",
        cascade="all, delete-orphan",
    )


class ClientGroupMember(BaseModelMixin, Base):
    __tablename__ = "client_group_members"

    group_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("client_groups.id", ondelete="CASCADE"),
        index=True,
        nullable=False,
    )
    client_id: Mapped[uuid.UUID] = mapped_column(
        ForeignKey("clients.id", ondelete="CASCADE"),
        index=True,
        nullable=False,
    )

    group: Mapped[ClientGroup] = relationship(back_populates="members")
    client: Mapped[Client] = relationship()
