import asyncpg

from common.postgres_connection_pool import format_vector_for_pgvector

BEST_MATCH_PER_FRAME_QUERY = """
WITH matches AS (
    SELECT frame_id, embedding <=> $1::vector AS cosine_distance, NULL::real[] AS matched_box
    FROM embeddings WHERE user_id = $2
    UNION ALL
    SELECT frame_id, embedding <=> $1::vector AS cosine_distance, box_xywh_normalized AS matched_box
    FROM crop_embeddings WHERE user_id = $2
),
best_match_per_frame AS (
    SELECT DISTINCT ON (frame_id) frame_id, cosine_distance, matched_box FROM matches ORDER BY frame_id, cosine_distance
)
SELECT best_match_per_frame.frame_id, best_match_per_frame.cosine_distance, best_match_per_frame.matched_box,
       embeddings.embedding::real[] AS embedding, frames.session_id, frames.received_at_ms, frames.metadata
FROM best_match_per_frame JOIN embeddings USING (frame_id) JOIN frames USING (frame_id)
WHERE best_match_per_frame.cosine_distance < $3
ORDER BY best_match_per_frame.cosine_distance
LIMIT $4
"""


class FrameSearchRepository:
    def __init__(self, connection_pool: asyncpg.Pool):
        self.connection_pool = connection_pool

    async def find_frames_closest_to_embedding(
        self, user_id: str, query_embedding: list[float], max_cosine_distance: float, result_limit: int
    ) -> list[dict]:
        rows = await self.connection_pool.fetch(
            BEST_MATCH_PER_FRAME_QUERY, format_vector_for_pgvector(query_embedding), user_id, max_cosine_distance, result_limit
        )
        return [dict(row) for row in rows]
