CREATE EXTENSION IF NOT EXISTS vector;

CREATE TABLE sessions (
    session_id TEXT PRIMARY KEY,
    user_id TEXT NOT NULL,
    started_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE frames (
    frame_id TEXT PRIMARY KEY,
    session_id TEXT NOT NULL,
    user_id TEXT NOT NULL,
    frame_index BIGINT NOT NULL,
    received_at_ms BIGINT NOT NULL,
    width INT NOT NULL,
    height INT NOT NULL,
    file_path TEXT NOT NULL,
    metadata JSONB
);

CREATE TABLE scenes (
    scene_id TEXT PRIMARY KEY,
    frame_id TEXT NOT NULL,
    session_id TEXT NOT NULL,
    user_id TEXT NOT NULL,
    kind TEXT NOT NULL,
    objects JSONB NOT NULL,
    created_at_ms BIGINT NOT NULL
);

CREATE TABLE embeddings (
    frame_id TEXT PRIMARY KEY,
    user_id TEXT NOT NULL,
    embedding VECTOR(2048) NOT NULL
);

CREATE TABLE crop_embeddings (
    frame_id TEXT NOT NULL,
    user_id TEXT NOT NULL,
    box_xywh_normalized REAL[] NOT NULL,
    embedding VECTOR(2048) NOT NULL,
    PRIMARY KEY (frame_id, box_xywh_normalized)
);

CREATE TABLE tracked_items (
    user_id TEXT NOT NULL,
    name TEXT NOT NULL,
    PRIMARY KEY (user_id, name)
);

CREATE TABLE dismissed_sightings (
    user_id TEXT NOT NULL,
    item_name TEXT NOT NULL,
    frame_id TEXT NOT NULL,
    PRIMARY KEY (user_id, item_name, frame_id)
);
