import numpy as np

NEAR_DUPLICATE_COSINE_DISTANCE = 0.2


def drop_near_duplicate_frames(frames_best_first: list[dict], result_limit: int) -> list[dict]:
    kept_frames: list[dict] = []
    kept_unit_embeddings: list[np.ndarray] = []
    for frame in frames_best_first:
        embedding = np.asarray(frame.pop("embedding"), dtype=np.float32)
        unit_embedding = embedding / np.linalg.norm(embedding)
        if any(1 - float(unit_embedding @ kept) < NEAR_DUPLICATE_COSINE_DISTANCE for kept in kept_unit_embeddings):
            continue
        kept_frames.append(frame)
        kept_unit_embeddings.append(unit_embedding)
        if len(kept_frames) == result_limit:
            break
    return kept_frames
