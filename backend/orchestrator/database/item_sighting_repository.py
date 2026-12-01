import asyncpg


class ItemSightingRepository:
    def __init__(self, connection_pool: asyncpg.Pool):
        self.connection_pool = connection_pool

    async def find_recent_tracked_item_sightings(self, user_id: str, result_limit: int) -> list[dict]:
        rows = await self.connection_pool.fetch(
            "SELECT scenes.frame_id, scenes.kind, detected_object->>'label' AS label, "
            "(detected_object->>'confidence')::float AS confidence, frames.received_at_ms, frames.metadata "
            "FROM scenes JOIN frames USING (frame_id), jsonb_array_elements(scenes.objects) detected_object "
            "WHERE scenes.user_id = $1 "
            "AND detected_object->>'label' IN (SELECT name FROM tracked_items WHERE user_id = $1) "
            "ORDER BY frames.received_at_ms DESC LIMIT $2",
            user_id, result_limit,
        )
        return [{**dict(row), "image_url": f"/frames/{row['frame_id']}"} for row in rows]
