# ElevateX Email Archive System
## Ai Dynamic Advisory | Internal Tool

---

## 🚀 Session Startup — Read This First

Every new chat session must follow this sequence before doing anything:

**Step 1 — Read project state:**
```bash
cat BUILD_STATUS.md
cat DECISIONS.md
cat KNOWN_ISSUES.md
```

**Step 2 — Ask the developer:**
> "According to BUILD_STATUS.md we are on [phase and task].
> Confirm:
> 1. Is this still correct?
> 2. Any blockers not in KNOWN_ISSUES.md?
> 3. What do you want to work on today?"

**Step 3 — Wait for answer before doing anything.**

**Step 4 — Load relevant IMPLEMENTATION_WORKFLOW.md section:**
```bash
grep -n "## PHASE" IMPLEMENTATION_WORKFLOW.md
```

---

## Project Identity

| Field | Value |
|---|---|
| **App** | ElevateX Email Archive System |
| **Agency** | Ai Dynamic Advisory |
| **Client** | ElevateX |
| **Type** | Internal web app (not public-facing) |
| **Description** | Natural language search over Microsoft 365 archive mailboxes using Claude Sonnet and pgvector hybrid search |
| **Production URL** | TBD — deploy to existing ElevateX infrastructure |

---

## Tech Stack

| Layer | Tool | Version | Docs |
|---|---|---|---|
| Frontend | Next.js | 15 (App Router) | https://nextjs.org/docs |
| Language | TypeScript | 5.x | https://www.typescriptlang.org/docs |
| Database | Supabase (PostgreSQL) | Existing | https://supabase.com/docs |
| Vector search | pgvector | 0.7+ | https://github.com/pgvector/pgvector |
| Embeddings | OpenAI text-embedding-3-small | Latest | https://platform.openai.com/docs/guides/embeddings |
| Classification | Claude Haiku 4.5 | Latest | https://docs.anthropic.com/en/docs/about-claude/models/overview |
| Search agent | Claude Sonnet 4.6 | Latest | https://docs.anthropic.com/en/docs/about-claude/models/overview |
| Automation | n8n | Self-hosted (aiautomata.co.za) | https://docs.n8n.io |
| Email source | Microsoft Graph API | v1.0 | https://learn.microsoft.com/en-us/graph/overview |
| Full-text search | PostgreSQL FTS | Native | https://www.postgresql.org/docs/current/textsearch.html |
| Internal auth | Supabase Auth | Existing | https://supabase.com/docs/guides/auth |

---

## File Structure

```
elevate-x-email-archive/
├── app/
│   ├── (auth)/
│   │   └── login/
│   │       └── page.tsx              # Supabase Auth login
│   ├── search/
│   │   └── page.tsx                  # Main search interface
│   ├── email/
│   │   └── [id]/
│   │       └── page.tsx              # Email viewer
│   ├── api/
│   │   ├── search/
│   │   │   └── route.ts              # POST — Claude Sonnet agent
│   │   ├── email/
│   │   │   └── [id]/
│   │   │       └── route.ts          # GET — full email by ID
│   │   └── health/
│   │       └── route.ts              # GET — health check
│   ├── layout.tsx
│   └── globals.css
├── components/
│   ├── search/
│   │   ├── SearchBar.tsx
│   │   ├── DeptFilter.tsx
│   │   └── ResultsList.tsx
│   ├── email/
│   │   ├── EmailViewer.tsx
│   │   └── ThreadView.tsx
│   └── ui/
│       ├── Badge.tsx
│       └── LoadingSpinner.tsx
├── lib/
│   ├── agent/
│   │   ├── search-agent.ts           # Claude Sonnet agent runner
│   │   └── tools.ts                  # search_emails + get_thread definitions
│   ├── search/
│   │   ├── hybrid-search.ts          # Calls search_emails() SQL function
│   │   └── embeddings.ts             # OpenAI embedding generation (batched)
│   ├── ingestion/
│   │   ├── graph-client.ts           # Microsoft Graph API client
│   │   └── classifier.ts             # Claude Haiku department classifier
│   └── supabase/
│       ├── client.ts                 # Browser Supabase client (anon key)
│       └── server.ts                 # Server Supabase client (service role)
├── scripts/
│   ├── seed-test-data.ts             # Insert synthetic test emails
│   └── verify-pipeline.ts            # End-to-end pipeline smoke test
├── n8n-workflows/
│   └── graph-api-ingestion.json      # n8n workflow export
├── supabase/
│   └── migrations/
│       ├── 001_initial_schema.sql    # emails table + indexes
│       └── 002_search_function.sql   # search_emails() hybrid SQL function
├── .claude/
│   ├── agents/
│   ├── skills/
│   ├── rules/
│   └── hooks/
│       └── skill-evaluator.sh
├── CLAUDE.md
├── settings.json
├── .mcp.json
├── BUILD_STATUS.md
├── DECISIONS.md
├── KNOWN_ISSUES.md
├── technical-defaults.md
├── design-rules.md
├── workflow.md
└── IMPLEMENTATION_WORKFLOW.md
```

---

## Route Map

| Route | File | Method | Purpose |
|---|---|---|---|
| `/` | `app/page.tsx` | GET | Redirect to `/search` if authenticated, `/login` if not |
| `/login` | `app/(auth)/login/page.tsx` | GET | Supabase Auth email/password login |
| `/search` | `app/search/page.tsx` | GET | Main search interface with query input + dept filter |
| `/email/[id]` | `app/email/[id]/page.tsx` | GET | Full email viewer + thread navigation |
| `/api/search` | `app/api/search/route.ts` | POST | Claude Sonnet search agent — body: `{ query, dept_filter? }` |
| `/api/email/[id]` | `app/api/email/[id]/route.ts` | GET | Full email record by UUID |
| `/api/health` | `app/api/health/route.ts` | GET | Returns 200 + Supabase connection status |

---

## Environment Variables

```bash
# Supabase — NEXT_PUBLIC_ vars are safe for browser
NEXT_PUBLIC_SUPABASE_URL=            # Your Supabase project URL
NEXT_PUBLIC_SUPABASE_ANON_KEY=       # Safe for browser — RLS enforced
SUPABASE_SERVICE_ROLE_KEY=           # SERVER-SIDE ONLY — never NEXT_PUBLIC_

# Anthropic
ANTHROPIC_API_KEY=                   # SERVER-SIDE ONLY — never NEXT_PUBLIC_

# OpenAI (embeddings)
OPENAI_API_KEY=                      # SERVER-SIDE ONLY — never NEXT_PUBLIC_

# Microsoft Graph API
GRAPH_TENANT_ID=                     # Azure AD tenant ID
GRAPH_CLIENT_ID=                     # Azure AD app client ID
GRAPH_CLIENT_SECRET=                 # SERVER-SIDE ONLY — never NEXT_PUBLIC_

# n8n
N8N_BASE_URL=https://aiautomata.co.za
N8N_API_KEY=                         # SERVER-SIDE ONLY

# App
NEXT_PUBLIC_APP_URL=http://localhost:3000
```

**Rule:** If a variable contains a secret (API key, client secret, service role key) it must NEVER have the `NEXT_PUBLIC_` prefix. Only `NEXT_PUBLIC_SUPABASE_URL` and `NEXT_PUBLIC_SUPABASE_ANON_KEY` are browser-safe.

---

## Deployment Workflow

| Environment | Branch | Domain | Purpose |
|---|---|---|---|
| Local | `feature/*` | `localhost:3000` | Development |
| Production | `main` | TBD (ElevateX infra) | Live internal tool |

**Daily development flow:**
```bash
# Start work
git checkout -b feature/[task-name]

# Develop and test locally
npm run dev

# Before committing — tests required by commit gate hook
npm test
touch /tmp/tests-passed

# Commit
git add [specific files — never git add .]
git commit -m "feat: [description]"

# Merge to main and deploy
git checkout main
git merge feature/[task-name]
git push origin main
# Deploy manually — see workflow.md
```

**Local dev commands:**
```bash
npm run dev          # Start Next.js dev server
npm run build        # Production build check
npm test             # Run Vitest
npm run typecheck    # npx tsc --noEmit
npx supabase db push # Apply pending migrations to production Supabase
```

---

## Build Workflow — 7 Steps

Follow this for every task before shipping:

1. **Write** — implement the feature or fix
2. **Review** — spawn `@code-reviewer` (has persistent memory of this codebase)
3. **QA Unit** — spawn `@qa-unit` (generates Vitest tests, mocks all SDKs)
4. **Fix** — apply all findings from reviewer and QA
5. **Build check** — `npm run build && npx tsc --noEmit`
6. **Ship** — merge to main, deploy to production
7. **Adversarial** — spawn `@code-auditor` after shipping for post-hoc adversarial review

Spawn `@code-reviewer` and `@qa-unit` in parallel — they cover independent concerns.

---

## Compound Learning Rule

When you find a bug or bad pattern — add it immediately to `.claude/rules/no-bad-patterns.md` with the file path, what went wrong, and the correct pattern. This file grows with every session. Never repeat a mistake that is already documented there.

---

## Agents

| Agent | Model | When to Spawn |
|---|---|---|
| `@code-reviewer` | sonnet (memory: project) | After every implementation — builds institutional codebase knowledge |
| `@code-auditor` | opus (adversarial) | After shipping — challenges Graph API pagination, embedding cost, RLS gaps, PST idempotency |
| `@qa-unit` | sonnet | After every implementation — generates Vitest tests with mocked SDKs |
| `@research` | sonnet | Before implementing unfamiliar APIs — fetches official docs first |
| `@devops-agent` | sonnet | n8n workflow changes, Supabase migrations, production deployment |

---

## Skills

| Skill | Command | When to Use |
|---|---|---|
| Codebase health check | `/audit` | Full 9-category parallel audit — run weekly |
| Codebase visualisation | `/visualise` | Generate interactive file tree in browser |
| Session recovery | `/restore-session` | Start of every session — recover prior context |
| Security scan | `/security-check` | Before every production deploy |
| Trigger ingestion | `/run-ingestion` | Pull new emails from Microsoft 365 via n8n |
| Fix missing embeddings | `/reindex` | Find and regenerate null embeddings |
| Fix missing dept tags | `/reclassify` | Find and regenerate null department classifications |
| Add database table | `/add-supabase-table` | Create new Supabase table with migration file |
| Add API route | `/add-api-route` | Create new Next.js App Router API route |

---

## Rules Directory

| File | Loads For | Purpose |
|---|---|---|
| `code-style.md` | All files (global) | TypeScript conventions, naming, no `any` |
| `security.md` | `app/api/**`, `middleware.ts` | Secret protection, auth checks on every route |
| `testing.md` | `*.test.ts`, `*.spec.ts` | Mock requirements, idempotency tests |
| `no-bad-patterns.md` | All files (global) | Grows each session — never repeat a caught mistake |
| `ingestion.md` | `lib/ingestion/**`, `n8n-workflows/**`, `scripts/**` | Graph API pagination, PST chunking, idempotency rules |
| `embeddings.md` | `lib/search/**` | HNSW index, batch calls, token limits |
| `agent-tools.md` | `lib/agent/**` | Tool definitions, token logging, empty result handling |

---

## MCP Connections

**Supabase MCP** — direct database access from Claude Code
```bash
npx @supabase/mcp-server-supabase@latest --access-token $SUPABASE_ACCESS_TOKEN
```
Docs: https://supabase.com/docs/guides/getting-started/mcp

**n8n MCP** — trigger and manage workflows at aiautomata.co.za
Set `N8N_BASE_URL=https://aiautomata.co.za` and `N8N_API_KEY` in `.mcp.json` env.
Docs: https://docs.n8n.io

**GitHub MCP** — PR and issue management
Set `GITHUB_PERSONAL_ACCESS_TOKEN` in `.mcp.json` env.

**Microsoft Graph** — no native MCP server exists. All Graph API operations are handled by n8n workflows. Use the n8n MCP to trigger Graph API workflows from Claude Code.

---

## Common Tasks

**Add a new database table:**
Use `/add-supabase-table [table name and fields]`
Creates a numbered migration file in `supabase/migrations/`.

**Add a new API route:**
Use `/add-api-route [method path]`
Creates `route.ts` in `app/api/` with Supabase auth check.

**Trigger email ingestion:**
Use `/run-ingestion [mailbox@domain.com]`
Triggers n8n workflow, polls status, reports count.

**Fix emails missing embeddings:**
Use `/reindex`
Finds null embeddings and regenerates in batches of 100.

**Fix emails missing department tags:**
Use `/reclassify`
Finds null departments and reruns Claude Haiku classification.
