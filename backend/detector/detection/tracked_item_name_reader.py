import asyncpg


class TrackedItemNameReader:
    def __init__(self, connection_pool: asyncpg.Pool):
        self.connection_pool = connection_pool

    async def read_item_names(self, user_id: str) -> list[str]:
        rows = await self.connection_pool.fetch(
            "SELECT name FROM tracked_items WHERE user_id = $1 ORDER BY name", user_id
        )
        return [row["name"] for row in rows]
