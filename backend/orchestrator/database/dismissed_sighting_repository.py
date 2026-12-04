import asyncpg


class DismissedSightingRepository:
    def __init__(self, connection_pool: asyncpg.Pool):
        self.connection_pool = connection_pool

    async def dismiss(self, user_id: str, item_name: str, frame_id: str) -> None:
        await self.connection_pool.execute(
            "INSERT INTO dismissed_sightings (user_id, item_name, frame_id) VALUES ($1, $2, $3) ON CONFLICT DO NOTHING",
            user_id, item_name, frame_id,
        )

    async def read_dismissed_frame_ids_by_item_name(self, user_id: str) -> dict[str, set[str]]:
        rows = await self.connection_pool.fetch(
            "SELECT item_name, frame_id FROM dismissed_sightings WHERE user_id = $1", user_id
        )
        dismissed_frame_ids_by_item_name: dict[str, set[str]] = {}
        for row in rows:
            dismissed_frame_ids_by_item_name.setdefault(row["item_name"], set()).add(row["frame_id"])
        return dismissed_frame_ids_by_item_name
