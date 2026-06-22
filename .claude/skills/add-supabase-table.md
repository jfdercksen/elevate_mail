---
name: add-supabase-table
description: Create a new Supabase database table with a versioned migration file. Use when asked to add a table, create a new entity in the database, or extend the schema.
allowed-tools: Read, Write, Glob, Bash
argument-hint: table name and field descriptions (e.g. "ingestion_log table with mailbox, run_at, emails_count, status")
---

# /add-supabase-table — Create Supabase Migration

Current migrations: !`ls supabase/migrations/ 2>/dev/null || echo "migrations directory not found"`

## Step 1 — Determine next migration number

```bash
ls supabase/migrations/ | sort | tail -1
```
Increment the number by 1 for the new migration.

## Step 2 — Create migration file

File name format: `supabase/migrations/NNN_table_name.sql`

Migration template:

```sql
-- NNN_table_name.sql
-- Purpose: [description from argument]

create table [table_name] (
  id          uuid primary key default gen_random_uuid(),
  -- [fields from argument — use snake_case column names]
  created_at  timestamptz default now(),
  updated_at  timestamptz default now()
);

-- RLS: structure in place for Phase 2 — no policies in MVP
alter table [table_name] enable row level security;

-- Indexes (add based on expected query patterns)
-- create index on [table_name] ([column]) where applicable;

-- updated_at auto-update trigger
create or replace function set_updated_at()
returns trigger language plpgsql as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

create trigger set_updated_at
  before update on [table_name]
  for each row execute function set_updated_at();
```

## Step 3 — Apply migration

```bash
npx supabase db push
```

## Step 4 — Verify

```sql
SELECT column_name, data_type, is_nullable
FROM information_schema.columns
WHERE table_name = '[table_name]'
ORDER BY ordinal_position;
```

## Rules

- Migration numbers are sequential — never skip or reuse a number
- Never edit an existing migration file — always create a new one to make changes
- Always include `id`, `created_at`, `updated_at` at minimum
- Always enable RLS on every table (even if no policies are added in MVP)
- Column names must be snake_case
- Foreign key references must include `ON DELETE` behaviour
