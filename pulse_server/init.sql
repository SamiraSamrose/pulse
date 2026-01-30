CREATE EXTENSION IF NOT EXISTS vector;
CREATE EXTENSION IF NOT EXISTS pg_trgm;

CREATE TABLE IF NOT EXISTS github_events (
  id SERIAL PRIMARY KEY,
  event_id VARCHAR(255) UNIQUE NOT NULL,
  event_type VARCHAR(100) NOT NULL,
  actor VARCHAR(255) NOT NULL,
  repository VARCHAR(500) NOT NULL,
  payload JSONB,
  created_at TIMESTAMP NOT NULL,
  INDEX idx_repository (repository),
  INDEX idx_created_at (created_at),
  INDEX idx_event_type (event_type)
);

CREATE TABLE IF NOT EXISTS knowledge_nodes (
  id SERIAL PRIMARY KEY,
  title TEXT NOT NULL,
  content TEXT NOT NULL,
  node_type VARCHAR(100) NOT NULL,
  source_url TEXT,
  metadata JSONB,
  created_at TIMESTAMP NOT NULL,
  updated_at TIMESTAMP NOT NULL,
  INDEX idx_node_type (node_type),
  INDEX idx_created_at (created_at)
);

CREATE INDEX idx_knowledge_nodes_title_trgm ON knowledge_nodes USING gin(title gin_trgm_ops);
CREATE INDEX idx_knowledge_nodes_content_trgm ON knowledge_nodes USING gin(content gin_trgm_ops);

CREATE TABLE IF NOT EXISTS knowledge_edges (
  id SERIAL PRIMARY KEY,
  source_id INTEGER REFERENCES knowledge_nodes(id) ON DELETE CASCADE,
  target_id INTEGER REFERENCES knowledge_nodes(id) ON DELETE CASCADE,
  relationship_type VARCHAR(100) NOT NULL,
  weight DOUBLE PRECISION,
  metadata JSONB,
  created_at TIMESTAMP NOT NULL,
  INDEX idx_source_id (source_id),
  INDEX idx_target_id (target_id)
);

CREATE TABLE IF NOT EXISTS node_embeddings (
  id SERIAL PRIMARY KEY,
  node_id INTEGER UNIQUE REFERENCES knowledge_nodes(id) ON DELETE CASCADE,
  embedding vector(384),
  created_at TIMESTAMP DEFAULT NOW()
);

CREATE INDEX ON node_embeddings USING ivfflat (embedding vector_cosine_ops) WITH (lists = 100);

CREATE TABLE IF NOT EXISTS notifications (
  id SERIAL PRIMARY KEY,
  user_id VARCHAR(255) NOT NULL,
  title TEXT NOT NULL,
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

CREATE TABLE IF NOT EXISTS search_cache (
  id SERIAL PRIMARY KEY,
  query_hash VARCHAR(64) UNIQUE NOT NULL,
  query_text TEXT NOT NULL,
  result_node_ids INTEGER[],
  created_at TIMESTAMP DEFAULT NOW(),
  INDEX idx_query_hash (query_hash)
);
