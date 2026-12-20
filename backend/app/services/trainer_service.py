import uuid

from fastapi import status
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.exceptions import AppError
from app.models.trainer import Client, ClientGroup, ClientGroupMember
from app.models.user import User, UserRole
from app.repositories.trainer_repository import TrainerRepository
from app.schemas.trainer import (
    ClientCreateRequest,
    ClientGroupCreateRequest,
    ClientGroupResponse,
    ClientGroupUpdateRequest,
    ClientResponse,
    ClientSummaryResponse,
    ClientUpdateRequest,
)


class TrainerService:
    def __init__(self, db: AsyncSession) -> None:
        self.db = db
        self.trainer_repo = TrainerRepository(db)

    @staticmethod
    def _ensure_owner_or_admin(owner_id: uuid.UUID, current_user: User, resource_name: str) -> None:
        if owner_id != current_user.id and current_user.role != UserRole.ADMIN:
            raise AppError(
                status_code=status.HTTP_403_FORBIDDEN,
                code="FORBIDDEN",
                message=f"You do not have permission to access this {resource_name}",
            )

    @staticmethod
    def _serialize_group(group: ClientGroup) -> ClientGroupResponse:
        active_clients = [
            ClientSummaryResponse.model_validate(m.client)
            for m in group.members
            if not m.is_deleted and m.client is not None and not m.client.is_deleted
        ]
        return ClientGroupResponse(
            id=group.id,
            trainer_id=group.trainer_id,
            name=group.name,
            description=group.description,
            clients=active_clients,
            created_at=group.created_at,
            updated_at=group.updated_at,
        )

    # --- Clients ---

    async def list_clients(self, current_user: User) -> list[ClientResponse]:
        items = await self.trainer_repo.list_clients(current_user.id)
        return [ClientResponse.model_validate(c) for c in items]

    async def get_client(self, client_id: uuid.UUID, current_user: User) -> ClientResponse:
        client = await self._get_owned_client(client_id, current_user)
        return ClientResponse.model_validate(client)

    async def create_client(
        self,
        payload: ClientCreateRequest,
        current_user: User,
    ) -> ClientResponse:
        client = Client(
            trainer_id=current_user.id,
            name=payload.name.strip(),
            email=payload.email.strip().lower() if payload.email else None,
            notes=payload.notes.strip() if payload.notes else None,
        )
        await self.trainer_repo.create_client(client)
        await self.db.commit()
        await self.db.refresh(client)
        return ClientResponse.model_validate(client)

    async def update_client(
        self,
        client_id: uuid.UUID,
        payload: ClientUpdateRequest,
        current_user: User,
    ) -> ClientResponse:
        client = await self._get_owned_client(client_id, current_user)
        fields = payload.model_fields_set
        if "name" in fields and payload.name is not None:
            client.name = payload.name.strip()
        if "email" in fields:
            client.email = payload.email.strip().lower() if payload.email else None
        if "notes" in fields:
            client.notes = payload.notes.strip() if payload.notes else None
        await self.db.commit()
        await self.db.refresh(client)
        return ClientResponse.model_validate(client)

    async def delete_client(self, client_id: uuid.UUID, current_user: User) -> None:
        client = await self._get_owned_client(client_id, current_user)
        await self.trainer_repo.soft_delete_client(client)
        await self.db.commit()

    # --- Client Groups ---

    async def list_groups(self, current_user: User) -> list[ClientGroupResponse]:
        items = await self.trainer_repo.list_groups(current_user.id)
        return [self._serialize_group(g) for g in items]

    async def get_group(self, group_id: uuid.UUID, current_user: User) -> ClientGroupResponse:
        group = await self._get_owned_group(group_id, current_user)
        return self._serialize_group(group)

    async def create_group(
        self,
        payload: ClientGroupCreateRequest,
        current_user: User,
    ) -> ClientGroupResponse:
        unique_ids = list(dict.fromkeys(payload.client_ids))
        await self._validate_clients_owned(unique_ids, current_user.id, current_user)

        group = ClientGroup(
            trainer_id=current_user.id,
            name=payload.name.strip(),
            description=payload.description.strip() if payload.description else None,
            members=[ClientGroupMember(client_id=cid) for cid in unique_ids],
        )
        await self.trainer_repo.create_group(group)
        created_id = group.id
        await self.db.commit()
        self.db.expire_all()
        refreshed = await self.trainer_repo.get_group_by_id(created_id)
        assert refreshed is not None
        return self._serialize_group(refreshed)

    async def update_group(
        self,
        group_id: uuid.UUID,
        payload: ClientGroupUpdateRequest,
        current_user: User,
    ) -> ClientGroupResponse:
        group = await self._get_owned_group(group_id, current_user)
        fields = payload.model_fields_set
        if "name" in fields and payload.name is not None:
            group.name = payload.name.strip()
        if "description" in fields:
            group.description = payload.description.strip() if payload.description else None

        if payload.client_ids is not None:
            unique_ids = list(dict.fromkeys(payload.client_ids))
            await self._validate_clients_owned(unique_ids, group.trainer_id, current_user)
            for existing in group.members:
                if not existing.is_deleted:
                    existing.soft_delete()
            group.members.extend(ClientGroupMember(client_id=cid) for cid in unique_ids)

        await self.db.commit()
        self.db.expire_all()
        refreshed = await self.trainer_repo.get_group_by_id(group_id)
        assert refreshed is not None
        return self._serialize_group(refreshed)

    async def delete_group(self, group_id: uuid.UUID, current_user: User) -> None:
        group = await self._get_owned_group(group_id, current_user)
        await self.trainer_repo.soft_delete_group(group)
        await self.db.commit()

    # --- Helpers ---

    async def _get_owned_client(self, client_id: uuid.UUID, current_user: User) -> Client:
        client = await self.trainer_repo.get_client_by_id(client_id)
        if client is None:
            raise AppError(
                status_code=status.HTTP_404_NOT_FOUND,
                code="CLIENT_NOT_FOUND",
                message="Client not found",
            )
        self._ensure_owner_or_admin(client.trainer_id, current_user, "client")
        return client

    async def _get_owned_group(self, group_id: uuid.UUID, current_user: User) -> ClientGroup:
        group = await self.trainer_repo.get_group_by_id(group_id)
        if group is None:
            raise AppError(
                status_code=status.HTTP_404_NOT_FOUND,
                code="CLIENT_GROUP_NOT_FOUND",
                message="Client group not found",
            )
        self._ensure_owner_or_admin(group.trainer_id, current_user, "client group")
        return group

    async def _validate_clients_owned(
        self,
        client_ids: list[uuid.UUID],
        trainer_id: uuid.UUID,
        current_user: User,
    ) -> None:
        if not client_ids:
            return
        requested = set(client_ids)
        found = await self.trainer_repo.get_clients_by_ids(requested)
        found_map = {c.id: c for c in found}
        missing = sorted(str(cid) for cid in requested - set(found_map.keys()))
        if missing:
            raise AppError(
                status_code=status.HTTP_422_UNPROCESSABLE_CONTENT,
                code="CLIENT_NOT_FOUND",
                message="One or more clients do not exist",
                details=[{"missing_client_ids": missing}],
            )
        for client in found:
            if client.trainer_id != trainer_id and current_user.role != UserRole.ADMIN:
                raise AppError(
                    status_code=status.HTTP_403_FORBIDDEN,
                    code="FORBIDDEN",
                    message="Cannot assign a client belonging to another trainer",
                )
