-- Hybrid search function: 70% semantic (pgvector cosine) + 30% keyword (FTS ts_rank)
create or replace function search_emails(
  query_embedding  extensions.vector(1536),
  query_text       text,
  dept_filter      text    default null,
  result_limit     integer default 10
)
returns table (
  id              uuid,
  message_id      text,
  mailbox         text,
  subject         text,
  sender_email    text,
  sender_name     text,
  body_preview    text,
  department      text,
  received_at     timestamptz,
  thread_id       text,
  has_attachments boolean,
  score           float
)
language sql
stable
set search_path = public, extensions
as $$
  select
    e.id,
    e.message_id,
    e.mailbox,
    e.subject,
    e.sender_email,
    e.sender_name,
    e.body_preview,
    e.department,
    e.received_at,
    e.thread_id,
    e.has_attachments,
    (
      0.7 * (1 - (e.embedding <=> query_embedding)) +
      0.3 * ts_rank(e.fts_vector, websearch_to_tsquery('english', query_text))
    ) as score
  from emails e
  where
    e.embedding is not null
    and (dept_filter is null or e.department = dept_filter)
  order by score desc
  limit result_limit;
$$;
