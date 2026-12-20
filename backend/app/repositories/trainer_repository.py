import uuid

from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.orm import selectinload

from app.models.trainer import Client, ClientGroup, ClientGroupMember


def _group_load_options():
    return selectinload(
        ClientGroup.members.and_(ClientGroupMember.deleted_at.is_(None))
    ).selectinload(ClientGroupMember.client)


class TrainerRepository:
    def __init__(self, db: AsyncSession) -> None:
        self.db = db

    async def list_clients(self, trainer_id: uuid.UUID) -> list[Client]:
        stmt = (
            select(Client)
            .where(Client.trainer_id == trainer_id, Client.deleted_at.is_(None))
            .order_by(Client.name.asc())
        )
        result = await self.db.execute(stmt)
        return list(result.scalars().all())

    async def get_client_by_id(self, client_id: uuid.UUID) -> Client | None:
        stmt = select(Client).where(Client.id == client_id, Client.deleted_at.is_(None))
        result = await self.db.execute(stmt)
        return result.scalar_one_or_none()

    async def get_clients_by_ids(self, client_ids: set[uuid.UUID]) -> list[Client]:
        if not client_ids:
            return []
        stmt = select(Client).where(
            Client.id.in_(client_ids),
            Client.deleted_at.is_(None),
        )
        result = await self.db.execute(stmt)
        return list(result.scalars().all())

    async def create_client(self, client: Client) -> Client:
        self.db.add(client)
        await self.db.flush()
        return client

    async def soft_delete_client(self, client: Client) -> None:
        client.soft_delete()
        stmt = select(ClientGroupMember).where(
            ClientGroupMember.client_id == client.id,
            ClientGroupMember.deleted_at.is_(None),
        )
        result = await self.db.execute(stmt)
        for member in result.scalars().all():
            member.soft_delete()
        await self.db.flush()

    async def list_groups(self, trainer_id: uuid.UUID) -> list[ClientGroup]:
        stmt = (
            select(ClientGroup)
            .where(ClientGroup.trainer_id == trainer_id, ClientGroup.deleted_at.is_(None))
            .options(_group_load_options())
            .order_by(ClientGroup.name.asc())
        )
        result = await self.db.execute(stmt)
        return list(result.scalars().all())

    async def get_group_by_id(self, group_id: uuid.UUID) -> ClientGroup | None:
        stmt = (
            select(ClientGroup)
            .where(ClientGroup.id == group_id, ClientGroup.deleted_at.is_(None))
            .options(_group_load_options())
        )
        result = await self.db.execute(stmt)
        return result.scalar_one_or_none()

    async def create_group(self, group: ClientGroup) -> ClientGroup:
        self.db.add(group)
        await self.db.flush()
        return group

    async def soft_delete_group(self, group: ClientGroup) -> None:
        group.soft_delete()
        for member in group.members:
            if not member.is_deleted:
                member.soft_delete()
        await self.db.flush()
