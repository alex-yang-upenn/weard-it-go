import asyncpg


class TrackedItemRepository:
    def __init__(self, connection_pool: asyncpg.Pool):
        self.connection_pool = connection_pool

    async def replace_item_names(self, user_id: str, item_names: list[str]) -> None:
        async with self.connection_pool.acquire() as connection, connection.transaction():
            await connection.execute("DELETE FROM tracked_items WHERE user_id = $1", user_id)
            await connection.executemany(
                "INSERT INTO tracked_items (user_id, name) VALUES ($1, $2)",
                [(user_id, item_name) for item_name in item_names],
            )

    async def read_item_names(self, user_id: str) -> list[str]:
        rows = await self.connection_pool.fetch("SELECT name FROM tracked_items WHERE user_id = $1 ORDER BY name", user_id)
        return [row["name"] for row in rows]
