CREATE EXTENSION IF NOT EXISTS vector;

CREATE TABLE github_events (
    id SERIAL PRIMARY KEY,
    event_id VARCHAR(255) UNIQUE NOT NULL,
    event_type VARCHAR(100) NOT NULL,
    actor VARCHAR(255) NOT NULL,
    repository VARCHAR(500) NOT NULL,
    payload JSONB,
    created_at TIMESTAMP NOT NULL,
    INDEX idx_repository (repository),
    INDEX idx_created_at (created_at),
    INDEX idx_actor (actor)
);

CREATE TABLE knowledge_nodes (
    id SERIAL PRIMARY KEY,
    title VARCHAR(500) NOT NULL,
    content TEXT NOT NULL,
    node_type VARCHAR(100) NOT NULL,
    source_url TEXT,
    metadata JSONB,
    created_at TIMESTAMP NOT NULL,
    updated_at TIMESTAMP NOT NULL,
    INDEX idx_node_type (node_type),
    INDEX idx_created_at (created_at)
);

CREATE INDEX idx_knowledge_content ON knowledge_nodes USING GIN (to_tsvector('english', content));

CREATE TABLE knowledge_edges (
    id SERIAL PRIMARY KEY,
    source_id INTEGER NOT NULL REFERENCES knowledge_nodes(id) ON DELETE CASCADE,
    target_id INTEGER NOT NULL REFERENCES knowledge_nodes(id) ON DELETE CASCADE,
    relationship_type VARCHAR(100) NOT NULL,
    weight DOUBLE PRECISION,
    metadata JSONB,
    created_at TIMESTAMP NOT NULL,
    INDEX idx_source (source_id),
    INDEX idx_target (target_id)
);

CREATE TABLE node_embeddings (
    node_id INTEGER PRIMARY KEY REFERENCES knowledge_nodes(id) ON DELETE CASCADE,
    embedding vector(384)
);

CREATE INDEX ON node_embeddings USING ivfflat (embedding vector_cosine_ops) WITH (lists = 100);

CREATE TABLE notifications (
    id SERIAL PRIMARY KEY,
    user_id VARCHAR(255) NOT NULL,
    title VARCHAR(500) NOT NULL,
    message TEXT NOT NULL,
    notification_type VARCHAR(100) NOT NULL,
    metadata JSONB,
    is_read BOOLEAN DEFAULT FALSE,
    read_at TIMESTAMP,
    created_at TIMESTAMP NOT NULL,
    INDEX idx_user_id (user_id),
    INDEX idx_is_read (is_read),
    INDEX idx_created_at (created_at)
);
