import asyncpg


class FrameFileRepository:
    def __init__(self, connection_pool: asyncpg.Pool):
        self.connection_pool = connection_pool

    async def find_frame_file(self, frame_id: str) -> asyncpg.Record | None:
        return await self.connection_pool.fetchrow("SELECT file_path, width, height FROM frames WHERE frame_id = $1", frame_id)
