# No Bad Patterns — ElevateX Email Archive
# Scope: all files (global — loads every session)

This file grows with every session. When a bug is found or a bad pattern is caught during review,
add an entry here immediately so it is never repeated.

## How to add an entry

```
### [YYYY-MM-DD] — [short title describing the bad pattern]
**Found in:** [file path where it was caught]
**Wrong:**
[the bad code]
**Correct:**
[the correct code]
**Why:** [the specific reason this matters — cost, data loss, security, etc.]
```

After adding an entry, commit immediately:
`git add .claude/rules/no-bad-patterns.md && git commit -m "chore: document bad pattern — [title]"`

---

### 2026-06-22 — pgvector type must be schema-qualified as `extensions.vector` on Supabase
**Found in:** `supabase/migrations/001_initial_schema.sql`, `supabase/migrations/002_search_function.sql`
**Wrong:**
```sql
embedding vector(1536)
create index ... using hnsw (embedding vector_cosine_ops)
create function search_emails(query_embedding vector(1536), ...)
```
**Correct:**
```sql
embedding extensions.vector(1536)
create index ... using hnsw (embedding extensions.vector_cosine_ops)
create function search_emails(query_embedding extensions.vector(1536), ...)
  set search_path = public, extensions  -- required for <=> operator inside function body
```
**Why:** Supabase installs pgvector in the `extensions` schema, not `public`. Bare `vector` type references fail with "type does not exist" even after `create extension if not exists vector` runs (which is a no-op since it's pre-installed). The `<=>` cosine distance operator also lives in `extensions` — SQL functions need `set search_path = public, extensions` to resolve it inside the function body.
