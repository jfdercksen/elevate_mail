-- pgvector is pre-installed in the extensions schema on Supabase
-- All vector type references must be schema-qualified as extensions.vector

-- emails table
create table emails (
  id               uuid primary key default gen_random_uuid(),
  message_id       text unique not null,
  source           text not null check (source in ('graph')),
  mailbox          text not null,
  subject          text,
  sender_email     text,
  sender_name      text,
  recipients       jsonb,
  body_text        text,
  body_preview     text,
  department       text check (department in ('HR', 'Sales', 'Ops', 'Finance')),
  received_at      timestamptz,
  thread_id        text,
  has_attachments  boolean not null default false,
  embedding        extensions.vector(1536),
  fts_vector       tsvector generated always as (
                     to_tsvector('english',
                       coalesce(subject, '') || ' ' || coalesce(body_text, ''))
                   ) stored,
  created_at       timestamptz not null default now()
);

-- HNSW index for vector similarity search
create index emails_embedding_idx on emails
  using hnsw (embedding extensions.vector_cosine_ops)
  with (m = 16, ef_construction = 64);

-- GIN index for full-text search
create index emails_fts_idx on emails using gin (fts_vector);

-- Composite index for department-filtered queries sorted by date
create index emails_dept_received_idx on emails (department, received_at desc);

-- Index for thread retrieval
create index emails_thread_id_idx on emails (thread_id);

-- RLS enabled but no policies yet (all access via service role for MVP)
alter table emails enable row level security;
