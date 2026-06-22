# ElevateX Email Archive — Implementation Workflow
## Ai Dynamic Advisory | 14-Day Build Guide

This is the authoritative guide for building the ElevateX Email Archive System.
Every task references the exact agent or skill to use. Every instruction is actionable.
Read this at the start of every session: `grep -n "## PHASE" IMPLEMENTATION_WORKFLOW.md`

---

## Claude Code Documentation Reference

| Resource | URL |
|---|---|
| Sub-agents | https://docs.anthropic.com/en/docs/claude-code/sub-agents |
| Skills (slash commands) | https://docs.anthropic.com/en/docs/claude-code/slash-commands |
| Hooks | https://docs.anthropic.com/en/docs/claude-code/hooks |
| Memory | https://docs.anthropic.com/en/docs/claude-code/memory |
| Agent teams | https://docs.anthropic.com/en/docs/claude-code/agent-teams |
| MCP | https://docs.anthropic.com/en/docs/claude-code/mcp |
| Settings | https://docs.anthropic.com/en/docs/claude-code/settings |
| Models | https://docs.anthropic.com/en/docs/about-claude/models/overview |

---

## Deployment Workflow

| Environment | Branch | Purpose |
|---|---|---|
| Local | `feature/*` | Development and testing |
| Production | `main` | Live internal tool |

**No staging environment** — local → production direct per DECISIONS.md D008.

**Daily development flow:**
```bash
git checkout -b feature/[task-name]
npm run dev
npm test && touch /tmp/tests-passed
git add [specific files]
git commit -m "feat: [description]"
git checkout main && git merge feature/[task-name]
git push origin main
# Deploy — see Phase 4 for deployment commands
```

---

## How to Use This Document

**Spawn an agent:**
```
@code-reviewer review lib/search/embeddings.ts
@qa-unit write tests for lib/ingestion/graph-client.ts
@code-auditor review the complete ingestion pipeline
@research how does Microsoft Graph API pagination work with @odata.nextLink?
@devops-agent deploy the Next.js app to production
```

**Invoke a skill:**
```
/run-ingestion shared-archive@elevate.co.za
/reindex
/reclassify
/security-check
/audit
/restore-session
```

**Run a parallel agent team** (for independent concerns):
```
Spawn @code-reviewer and @qa-unit in parallel:
- @code-reviewer: review lib/search/hybrid-search.ts for correctness
- @qa-unit: write tests for lib/search/hybrid-search.ts
```
Reference: https://docs.anthropic.com/en/docs/claude-code/agent-teams

---

## Pre-Build Checklist

Complete every item before writing a single line of application code.

### Azure AD App Registration
- [ ] Go to https://portal.azure.com → Azure Active Directory → App registrations
- [ ] New registration: Name="ElevateX Email Archive", Single tenant, no redirect URI
- [ ] Copy Application (client) ID → `GRAPH_CLIENT_ID`
- [ ] Copy Directory (tenant) ID → `GRAPH_TENANT_ID`
- [ ] Certificates & secrets → New client secret → copy VALUE immediately → `GRAPH_CLIENT_SECRET`
- [ ] API permissions → Microsoft Graph → Application permissions → `Mail.Read`
- [ ] Grant admin consent — status must show green "Granted for [tenant]"
- [ ] Test token: `POST https://login.microsoftonline.com/$GRAPH_TENANT_ID/oauth2/v2.0/token` → verify `access_token` in response

### Supabase
- [ ] Confirm project URL → `NEXT_PUBLIC_SUPABASE_URL`
- [ ] Copy anon key → `NEXT_PUBLIC_SUPABASE_ANON_KEY`
- [ ] Copy service role key → `SUPABASE_SERVICE_ROLE_KEY`
- [ ] Enable pgvector: Dashboard → Database → Extensions → search "vector" → Enable
- [ ] Verify: `select * from pg_extension where extname = 'vector';` → returns one row
- [ ] Copy access token for MCP → `SUPABASE_ACCESS_TOKEN`

### n8n
- [ ] Confirm n8n accessible: `curl https://aiautomata.co.za/api/v1/workflows` → verify 200
- [ ] Generate API key → `N8N_API_KEY`

### API Keys
- [ ] Anthropic API key created → `ANTHROPIC_API_KEY`
- [ ] OpenAI API key created with $5+ credit → `OPENAI_API_KEY`
- [ ] GitHub personal access token → `GITHUB_PERSONAL_ACCESS_TOKEN`

### Target Mailboxes
- [ ] Mailbox 1: ____________________________
- [ ] Mailbox 2: ____________________________
- [ ] ElevateX staff email list collected

### Project Setup
- [ ] `npx create-next-app@latest elevate-x-email-archive --typescript --tailwind --eslint --app --src-dir no`
- [ ] `cd elevate-x-email-archive`
- [ ] `npm install @anthropic-ai/sdk openai @supabase/supabase-js @supabase/ssr`
- [ ] `npm install -D vitest @vitejs/plugin-react @vitest/coverage-v8`
- [ ] Create `.env.local` with all environment variables
- [ ] Create `.gitignore` entry for `.env.local`
- [ ] `git init && git add . && git commit -m "chore: initial Next.js scaffold"`

---

## PHASE 0 — Foundation
**Duration: Days 1–2 | Goal: Database live, health check returning 200**

### Task 0.1 — Supabase Schema Migrations

Spawn `@devops-agent`:
> "Create two Supabase migration files for the ElevateX Email Archive.
> Migration 001: emails table with columns: id (uuid pk), message_id (text unique not null), source (text not null — 'graph' or 'pst'), mailbox (text not null), subject (text), sender_email (text), sender_name (text), recipients (jsonb), body_text (text), body_preview (text), department (text — check constraint: HR, Sales, Ops, Finance, or null), received_at (timestamptz), thread_id (text), has_attachments (boolean default false), embedding (vector(1536)), fts_vector (tsvector generated always as to_tsvector('english', coalesce(subject,'') || ' ' || coalesce(body_text,'')) stored), created_at (timestamptz default now). Add: HNSW index on embedding (m=16, ef_construction=64, vector_cosine_ops), GIN index on fts_vector, composite index on (department, received_at DESC), index on thread_id.
> Migration 002: the search_emails SQL function with hybrid 70/30 cosine + FTS weighting.
> Apply with npx supabase db push and verify both are applied."

Verify:
```sql
SELECT count(*) FROM information_schema.columns WHERE table_name = 'emails';
-- Expected: 16 columns

SELECT indexname FROM pg_indexes WHERE tablename = 'emails';
-- Expected: 4 indexes including hnsw index
```

### Task 0.2 — Next.js Directory Structure

```bash
mkdir -p "app/(auth)/login" "app/search" "app/email/[id]" "app/api/search" "app/api/email/[id]" "app/api/health"
mkdir -p components/search components/email components/ui
mkdir -p lib/agent lib/search lib/ingestion lib/supabase
mkdir -p scripts n8n-workflows supabase/migrations
```

### Task 0.3 — Supabase Client Files

Create `lib/supabase/server.ts` (use `@supabase/ssr` `createServerClient` with cookies):

Reference: https://supabase.com/docs/guides/auth/server-side/nextjs

Create `lib/supabase/client.ts` (use `@supabase/ssr` `createBrowserClient`):

Create `lib/supabase/types.ts` with the `Email` type definition from `.claude/rules/code-style.md`.

### Task 0.4 — Health Check Route

Create `app/api/health/route.ts`:
```typescript
import { NextResponse } from 'next/server'
import { createServerClient } from '@/lib/supabase/server'

export async function GET() {
  const supabase = createServerClient()
  const start = Date.now()
  const { error } = await supabase.from('emails').select('id').limit(1)
  return NextResponse.json({
    status: error ? 'degraded' : 'ok',
    db_latency_ms: Date.now() - start,
    timestamp: new Date().toISOString()
  })
}
```

Test: `curl http://localhost:3000/api/health` → `{"status":"ok","db_latency_ms":N}`

### Task 0.5 — Environment Verification Script

Create `scripts/verify-env.ts`:
```typescript
const required = [
  'NEXT_PUBLIC_SUPABASE_URL', 'NEXT_PUBLIC_SUPABASE_ANON_KEY',
  'SUPABASE_SERVICE_ROLE_KEY', 'ANTHROPIC_API_KEY', 'OPENAI_API_KEY',
  'GRAPH_TENANT_ID', 'GRAPH_CLIENT_ID', 'GRAPH_CLIENT_SECRET',
  'N8N_BASE_URL', 'N8N_API_KEY',
]
let allPresent = true
for (const key of required) {
  if (!process.env[key]) { console.error(`MISSING: ${key}`); allPresent = false }
  else console.log(`OK: ${key}`)
}
if (!allPresent) process.exit(1)
console.log('\nAll environment variables present.')
```

Run: `npx tsx scripts/verify-env.ts`

**Phase 0 Sign-off Checklist:**
- [ ] `GET /api/health` returns `{ "status": "ok" }`
- [ ] `emails` table has 16 columns in Supabase
- [ ] 4 indexes present on emails table (including HNSW)
- [ ] `search_emails()` function deployed and testable via SQL editor
- [ ] `verify-env.ts` runs with zero errors
- [ ] `git commit -m "chore: phase 0 foundation complete"`

---

## PHASE 1 — Ingestion Pipeline
**Duration: Days 3–6 | Goal: 500+ real emails in Supabase, idempotency confirmed**

### Task 1.1 — Graph API Client

Spawn `@research` first:
> "Fetch https://learn.microsoft.com/en-us/graph/api/user-list-messages and https://learn.microsoft.com/en-us/graph/paging — I need to implement app-only Graph API access for shared mailboxes with full pagination."

Then implement `lib/ingestion/graph-client.ts`:
- `getAccessToken()` — client credentials flow
- `listMessages(mailbox, token)` — async generator yielding message batches
- Full `@odata.nextLink` loop per `.claude/rules/ingestion.md`
- `Retry-After` handling on 429

Spawn `@qa-unit`:
> "Write tests for lib/ingestion/graph-client.ts per .claude/rules/testing.md. Test pagination loop, 429 handling, and upsert idempotency."

Spawn `@code-reviewer`:
> "Review lib/ingestion/graph-client.ts — focus on nextLink loop completeness and 429 handling."

### Task 1.2 — Claude Haiku Classifier

Create `lib/ingestion/classifier.ts`:
- Accept `Array<{ id: string; subject: string | null; body_preview: string | null }>`
- Return `Array<{ id: string; department: 'HR' | 'Sales' | 'Ops' | 'Finance' | null }>`
- Use fixed system prompt from `.claude/rules/ingestion.md`
- Validate response strictly — only accept the 4 allowed values
- Log token usage

Spawn `@qa-unit` and `@code-reviewer` in parallel.

### Task 1.3 — Embedding Generation

Create `lib/search/embeddings.ts`:
```typescript
export const EMBEDDING_BATCH_SIZE = 100
export const MAX_EMBEDDING_TOKENS = 8191

export async function generateEmbeddings(
  items: Array<{ id: string; text: string }>
): Promise<Array<{ id: string; embedding: number[] }>>
```

- Chunk items into batches of `EMBEDDING_BATCH_SIZE`
- Truncate text to `MAX_EMBEDDING_TOKENS * 4` chars (approximation)
- Log cost per batch
- Return `{ id, embedding }` array

Spawn `@qa-unit` and `@code-reviewer` in parallel.

### Task 1.4 — n8n Graph API Ingestion Workflow

Spawn `@devops-agent`:
> "Build the n8n Graph API ingestion workflow at aiautomata.co.za. It must: accept mailbox parameter on manual trigger, get Graph API token via client credentials, list all messages with full nextLink pagination, classify each batch of emails with Claude Haiku, generate embeddings with OpenAI text-embedding-3-small in batches of 100, upsert to Supabase emails table with onConflict: message_id. Export the final workflow JSON to n8n-workflows/graph-api-ingestion.json."

### Task 1.5 — End-to-End Ingestion Test

Create `scripts/verify-pipeline.ts`:
- Insert 10 synthetic emails directly into Supabase
- Verify embeddings exist (embedding IS NOT NULL)
- Verify departments are set
- Run `supabase.rpc('search_emails', { query_text: 'test', query_vector: [...], dept_filter: null, result_limit: 5 })`
- Verify results return in correct order
- Clean up test emails (delete by message_id)

Run real ingestion on one mailbox:
```
/run-ingestion [mailbox-1@elevate.co.za]
```

Verify in Supabase SQL editor:
```sql
SELECT
  count(*) AS total,
  count(*) FILTER (WHERE embedding IS NOT NULL) AS embedded,
  count(*) FILTER (WHERE department IS NOT NULL) AS classified
FROM emails;
```

Run again → verify row count is identical (idempotency test).

Spawn `@code-auditor`:
> "Adversarially review the complete ingestion pipeline. Attack: nextLink loop for infinite loop risk, embedding batching for per-email API calls, upsert for insert fallback, classifier for non-null invalid values being stored."

**Phase 1 Sign-off Checklist:**
- [ ] 500+ real emails in Supabase with embedding IS NOT NULL
- [ ] 500+ emails with department IS NOT NULL (or documented null count)
- [ ] Idempotency confirmed: run pipeline twice, row count identical
- [ ] n8n Graph API workflow exported to n8n-workflows/graph-api-ingestion.json
- [ ] `@code-reviewer` approved ingestion pipeline
- [ ] `@code-auditor` found no critical issues
- [ ] `git commit -m "feat: phase 1 ingestion pipeline complete"`

---

## PHASE 2 — Search Layer
**Duration: Days 7–9 | Goal: /api/search returns relevant results for 20 real queries**

### Task 2.1 — Verify search_emails() SQL Function

Test the deployed function directly in Supabase SQL editor:
```sql
-- Generate a test vector (all zeros is fine for schema test)
SELECT * FROM search_emails(
  'quarterly budget',
  array_fill(0.0, ARRAY[1536])::vector,
  null,
  5
);
```
Verify it returns rows with `final_score` column.

If function needs adjustment, spawn `@devops-agent`.

### Task 2.2 — Hybrid Search TypeScript Function

Create `lib/search/hybrid-search.ts`:
```typescript
import { createServerClient } from '@/lib/supabase/server'
import { generateEmbeddings } from './embeddings'
import type { Email } from '@/lib/supabase/types'

export type SearchResult = Pick<Email, 'id' | 'subject' | 'sender_email' | 'sender_name' | 'department' | 'received_at' | 'body_preview' | 'thread_id'> & {
  final_score: number
}

export async function searchEmails(
  query: string,
  deptFilter: string | null,
  limit = 10
): Promise<SearchResult[]>
```

- Generate embedding for the query text
- Call `supabase.rpc('search_emails', { query_text, query_vector, dept_filter, result_limit })`
- Return results or empty array (never throw on empty)

Spawn `@qa-unit` and `@code-reviewer` in parallel.

### Task 2.3 — Claude Sonnet Search Agent

Spawn `@research` first:
> "Fetch https://docs.anthropic.com/en/docs/build-with-claude/tool-use — specifically the tool_use stop_reason handling and how to format tool results in a multi-turn conversation."

Create `lib/agent/tools.ts` — tool definitions per `.claude/rules/agent-tools.md`.

Create `lib/agent/search-agent.ts`:
- Accept `{ query: string; deptFilter?: string | null }`
- Generate query embedding
- Run Claude Sonnet with tool loop (max 3 rounds)
- Handle `search_emails` tool → call `searchEmails()`
- Handle `get_thread` tool → query emails by `thread_id`
- Log token usage after every Claude call
- Return `{ answer: string; emails: SearchResult[] }`

Spawn `@qa-unit` and `@code-reviewer` in parallel.

### Task 2.4 — API Routes

Create `app/api/search/route.ts` (POST):
- Auth check (401 if no session)
- Validate `query` is non-empty string (400)
- Validate `dept_filter` against allowlist if present (400)
- Call `runSearchAgent({ query, deptFilter })`
- Return `{ data: { answer, emails } }`

Create `app/api/email/[id]/route.ts` (GET):
- Auth check (401)
- Query `emails` table by UUID
- Return full email record (including `body_text`)
- 404 if not found

Spawn `@qa-unit` and `@code-reviewer` on both routes.

### Task 2.5 — Search Quality Validation

Run these 20 queries manually against real ingested data. Review each result for relevance:

```
"Who sent the most recent budget approval?"
"Show me emails about new employee onboarding"
"Any emails about the Q3 sales target?"
"HR policy changes in the last year"
"Emails from the finance team about invoices"
"What was discussed about the operations review?"
"Show me emails about salary increases"
"Any emails about client complaints?"
"Emails about Microsoft 365 or IT issues"
"Show me the most recent emails from management"
[10 more domain-specific queries from ElevateX context]
```

If quality is poor: run `/reindex` and `/reclassify`, then retest.

**Phase 2 Sign-off Checklist:**
- [ ] `POST /api/search` returns results in under 2 seconds
- [ ] Results are relevance-ordered (most relevant first)
- [ ] `dept_filter: 'HR'` only returns emails with department = 'HR'
- [ ] `GET /api/email/[id]` returns full email body
- [ ] Token usage logged after every Sonnet call in server logs
- [ ] `@code-auditor` reviewed agent: context window protection confirmed
- [ ] `git commit -m "feat: phase 2 search layer complete"`

---

## PHASE 3 — UI
**Duration: Days 10–12 | Goal: Login → search → view email works end-to-end in browser**

### Task 3.1 — Supabase Auth Setup and Login Page

Reference: https://supabase.com/docs/guides/auth/server-side/nextjs

Create `middleware.ts` at project root:
- Protect `/search` and `/email/*` routes
- Redirect unauthenticated users to `/login`
- Redirect authenticated users away from `/login` to `/search`

Create `app/(auth)/login/page.tsx`:
- Email + password form (no sign-up link — invite only)
- Submit calls Supabase `signInWithPassword`
- On success: redirect to `/search`
- On error: display error message inline
- Loading state on submit button

Spawn `@code-reviewer` on middleware.ts (auth protection is security-critical).

### Task 3.2 — Department Badge Component

Create `components/ui/Badge.tsx`:
```typescript
type Department = 'HR' | 'Sales' | 'Ops' | 'Finance' | null

const DEPT_COLOURS: Record<NonNullable<Department> | 'unknown', string> = {
  HR:      'bg-blue-100 text-blue-800',
  Sales:   'bg-green-100 text-green-800',
  Ops:     'bg-orange-100 text-orange-800',
  Finance: 'bg-purple-100 text-purple-800',
  unknown: 'bg-gray-100 text-gray-600',
}
```

Always include the text label — colour is never the only indicator.

### Task 3.3 — Search Page

Create `app/search/page.tsx` (server component — check auth, pass data):
Create `components/search/SearchBar.tsx` (client component — handles submit)
Create `components/search/DeptFilter.tsx` (client component — dropdown)
Create `components/search/ResultsList.tsx` (renders results + AI answer)

Layout: AI answer above result cards. Result count shown. Empty state handled.

### Task 3.4 — Email Viewer

Create `app/email/[id]/page.tsx` — fetch email, pass to viewer
Create `components/email/EmailViewer.tsx` — full email display

Include:
- Subject (h1)
- From, To, Date, DeptBadge
- Body text (prose, max-width 680px)
- "View Thread" button if `thread_id` exists
- "← Back to results" link

Create `components/email/ThreadView.tsx`:
- Fetch all emails sharing `thread_id`
- Display chronologically, most recent expanded, others collapsed

### Task 3.5 — Browser Testing

Test every flow manually in browser:
1. Visit `/search` without login → redirected to `/login`
2. Login with wrong password → error message displayed
3. Login with correct credentials → redirected to `/search`
4. Enter search query → results displayed with AI answer
5. Select department filter → results filtered correctly
6. Click result → email viewer opens
7. Click "View Thread" → thread view shows all emails in order
8. Click "← Back" → returns to search results

Run `/security-check` after UI is complete.

**Phase 3 Sign-off Checklist:**
- [ ] Login works: correct credentials → `/search`
- [ ] Login blocks: wrong credentials → error message, no crash
- [ ] Unauthenticated → `/login` redirect for all protected routes
- [ ] Search returns results with AI answer and result list
- [ ] Department filter changes results correctly
- [ ] Email viewer shows full body, correct department badge colour
- [ ] Thread view shows all emails in date order
- [ ] `/security-check` passes (all 9 checks)
- [ ] `git commit -m "feat: phase 3 UI complete"`

---

## PHASE 4 — Deploy and Verify
**Duration: Days 13–14 | Goal: Production live, both mailboxes ingested, staff searching**

### Task 4.1 — Production Build Verification

```bash
npm run build    # Must succeed with zero errors
npx tsc --noEmit # Must have zero type errors
npm test         # Must pass
```

Do not proceed if any of these fail.

### Task 4.2 — Production Deployment

Spawn `@devops-agent`:
> "Deploy the ElevateX Email Archive Next.js app to production. Verify /api/health returns {status:'ok'} after deployment."

**If VPS:**
```bash
git push origin main
ssh user@vps-ip
cd /var/www/elevate-x-email-archive
git pull origin main
npm ci && npm run build
pm2 restart elevate-x-email-archive || pm2 start npm --name "elevate-x-email-archive" -- start
```

**If Vercel:** `vercel --prod`

Verify: `curl https://[production-url]/api/health` → `{ "status": "ok" }`

### Task 4.3 — Full Ingestion — Both Mailboxes

```
/run-ingestion [mailbox-1@elevate.co.za]
```
Wait for completion, verify count.

```
/run-ingestion [mailbox-2@elevate.co.za]
```
Wait for completion, verify count.

### Task 4.4 — Fix Null Values

After full ingestion:
```
/reindex
```
Wait for completion.

```
/reclassify
```
Wait for completion.

Verify final state in Supabase:
```sql
SELECT
  count(*) AS total,
  count(*) FILTER (WHERE embedding IS NOT NULL) AS embedded,
  count(*) FILTER (WHERE department IS NOT NULL) AS classified,
  count(DISTINCT mailbox) AS mailboxes
FROM emails;
```
Target: `embedded = total`, `classified >= total * 0.90`.

### Task 4.5 — Staff Onboarding

Issue Supabase Auth invites:
- Dashboard → Authentication → Users → Invite user
- Or use Admin API for bulk invites

Send each staff member their login link.

### Task 4.6 — Acceptance Testing

Have 2–3 ElevateX staff members run real-world searches they would actually use.
Document each query and rate the result quality: good / acceptable / poor.

If quality is poor on specific queries: check embeddings exist, check FTS index populated, consider adjusting hybrid weights (document in DECISIONS.md if changed).

### Task 4.7 — Final Adversarial Audit

Spawn `@code-auditor`:
> "Final adversarial review of the complete ElevateX Email Archive System now in production. Attack: PST idempotency (what if parse-pst.py runs twice on the same file), n8n webhook security (is X-Webhook-Secret enforced), dept_filter SQL injection (can a user pass a malicious string), ANTHROPIC_API_KEY browser exposure (any path to client components), context window with very long emails."

### Task 4.8 — Tag Release

```bash
git tag v1.0.0
git push origin v1.0.0
```

**Phase 4 Sign-off Checklist:**
- [ ] `GET /api/health` returns `{ "status": "ok" }` on production URL
- [ ] Both mailboxes fully ingested via Graph API
- [ ] PST archive import complete
- [ ] `/reindex` and `/reclassify` run — null counts minimised
- [ ] At least 2 ElevateX staff have logged in and searched successfully
- [ ] 10 real queries validated as "good" or "acceptable"
- [ ] `@code-auditor` final review — no critical issues
- [ ] `git tag v1.0.0 && git push origin v1.0.0`

---

## Post-Launch — 30-Day Monitoring Plan

| Week | Action | Who | Alert Threshold |
|---|---|---|---|
| Week 1 | Run `/audit` | Developer | Any FAIL |
| Week 1 | Check Anthropic API spend | Developer | > R2,000/month |
| Week 2 | Run `/reindex` | Developer | Any null embeddings |
| Week 2 | Run `/reclassify` | Developer | Null dept > 5% of total |
| Week 3 | Collect staff feedback on search quality | ElevateX | Poor results on >3 queries |
| Week 4 | Review n8n workflow execution logs | Developer | Any failed runs |
| Day 30 | Phase 2 scoping conversation | Developer + ElevateX | — |

---

## Phase 2 Preview

The following will be scoped as a separate engagement after MVP sign-off and validation:
- Scale to all 50 mailboxes
- Email attachment indexing and search (PDFs, Office documents)
- Department-level Row Level Security
- Delta sync — incremental Graph API updates
- Streaming Claude Sonnet responses
- Search history and saved searches
- API cost dashboard
- Reclassification workflow UI
- Mobile-optimised UI
- Admin tooling for mailbox management
- Microsoft SSO (replace email/password auth)

---

## Quick Reference Cheat Sheet

| I need to... | Use this |
|---|---|
| Pull new emails from Microsoft 365 | `/run-ingestion [mailbox@domain]` |
| Fix emails with no vector embeddings | `/reindex` |
| Fix emails with no department tags | `/reclassify` |
| Check codebase health | `/audit` |
| Security scan before deploying | `/security-check` |
| Recover context from last session | `/restore-session` |
| See the file structure visually | `/visualise` |
| Add a new database table | `/add-supabase-table [description]` |
| Add a new API endpoint | `/add-api-route [method path]` |
| Review code I just wrote | `@code-reviewer review [file]` |
| Adversarially challenge my implementation | `@code-auditor` |
| Write tests for a module | `@qa-unit write tests for [file]` |
| Research an unfamiliar API | `@research [question]` |
| Deploy or manage n8n / Supabase | `@devops-agent [task]` |
