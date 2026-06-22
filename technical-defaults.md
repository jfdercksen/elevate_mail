# Technical Defaults — ElevateX Email Archive
## Ai Dynamic Advisory | Stack-specific coding standards

Every rule references a specific technology in this stack. No generic advice.

---

## Next.js 15 — App Router

- Use App Router exclusively — no Pages Router patterns, no `getServerSideProps`, no `getStaticProps`
- All components are React Server Components by default — add `'use client'` only when using browser APIs, event handlers, or hooks
- Co-locate API routes with their feature: `app/api/search/route.ts` not a separate `pages/api/` directory
- Use `NextResponse.json()` for all API responses — never `res.json()` (Pages Router pattern)
- Middleware lives at `middleware.ts` in the project root — not inside `app/`
- Docs: https://nextjs.org/docs/app/building-your-application/routing

## TypeScript

- `strict: true` in `tsconfig.json` — non-negotiable
- No `any` type — use `unknown` and narrow with type guards
- No `as unknown as X` casting — fix the actual type
- All function parameters and return types explicitly typed
- Type for DB row: define `type Email = { id: string; message_id: string; ... }` in `lib/supabase/types.ts`
- Run check before every commit: `npx tsc --noEmit`
- Docs: https://www.typescriptlang.org/tsconfig#strict

## Supabase Client Usage

Two clients exist — use the correct one:

```typescript
// lib/supabase/server.ts — for API routes and server components
import { createServerClient } from '@supabase/ssr'
// Uses SUPABASE_SERVICE_ROLE_KEY for internal ops

// lib/supabase/client.ts — for browser components only
import { createBrowserClient } from '@supabase/ssr'
// Uses NEXT_PUBLIC_SUPABASE_ANON_KEY only
```

- Never import `server.ts` in a `'use client'` component
- Never import service role key anywhere except `lib/supabase/server.ts`
- Never bypass RLS from client code using the service role key
- Docs: https://supabase.com/docs/guides/auth/server-side/nextjs

## Supabase Database

- Never modify the schema with raw SQL in the Supabase dashboard — always create a migration file
- Migration files in `supabase/migrations/` numbered sequentially: `001_`, `002_`, `003_`
- Apply migrations: `npx supabase db push`
- Never skip a migration number — if you need to revert, create a new migration
- Never use `DROP TABLE` or `TRUNCATE` in a migration without an explicit rollback plan documented in DECISIONS.md
- Column names: snake_case (enforced by PostgreSQL convention)

## Microsoft Graph API

- Always use app-only authentication (client credentials) — never delegated for n8n automation
- Token endpoint: `POST https://login.microsoftonline.com/{tenant_id}/oauth2/v2.0/token`
- Body: `grant_type=client_credentials&client_id=...&client_secret=...&scope=https://graph.microsoft.com/.default`
- Always follow `@odata.nextLink` in a loop — never assume one page contains all messages
- Rate limit: 10,000 requests per 10 minutes — handle `429 Too Many Requests` with `Retry-After` header
- Log emails retrieved per page and total per run
- Docs: https://learn.microsoft.com/en-us/graph/api/user-list-messages

## OpenAI Embeddings

- Model: `text-embedding-3-small` — 1536 dimensions, $0.02/MTok
- Batch size: exactly 100 items per API call — never per-email calls
- Truncate input to 8,191 tokens before embedding — OpenAI hard limit
- Combine subject and body: `${subject}\n\n${body_text}` before truncating
- Log token count and cost estimate after every batch call
- Docs: https://platform.openai.com/docs/guides/embeddings

## Claude Haiku — Department Classification

- Model: `claude-haiku-4-5-20251001`
- System prompt (fixed — do not change without updating DECISIONS.md D002):
  `"Classify this email as exactly one of: HR, Sales, Ops, Finance. Reply with only the category name. If genuinely unclear, reply with: null"`
- Only accept responses that are exactly `HR`, `Sales`, `Ops`, `Finance`, or `null`
- Any other response → set department to `null`, log the unexpected response
- Docs: https://docs.anthropic.com/en/docs/about-claude/models/overview

## Claude Sonnet — Search Agent

- Model: `claude-sonnet-4-6`
- Maximum tool call rounds: 3 — add counter to prevent infinite loops
- Log token usage after every call: `{ input_tokens, output_tokens }`
- System prompt must be a static string — never inject user input into the system prompt
- Truncate email bodies to 2,000 characters before passing as tool results to Claude
- If a thread has more than 20 emails, pass only the 10 most recent + a count
- Docs: https://docs.anthropic.com/en/docs/build-with-claude/tool-use

## pgvector HNSW

- Index parameters: `m=16, ef_construction=64` — set at creation, cannot be changed without rebuilding
- Use cosine distance (`vector_cosine_ops`) — all embeddings use the same model so cosine is appropriate
- Always check query plan includes HNSW scan: `EXPLAIN SELECT ... ORDER BY embedding <=> $1 LIMIT 20`
- The HNSW index only kicks in when the query does not have a `WHERE` clause that forces a sequential scan
- Docs: https://github.com/pgvector/pgvector#hnsw

## Error Handling

- Every `try/catch` block in an API route must log the error: `console.error('[route-name]:', error)`
- Never swallow errors silently — empty catch blocks are forbidden
- Return consistent error shape from all API routes: `{ error: 'message' }` with appropriate status code
- The `/api/health` route must return latency alongside status — not just `{ status: 'ok' }`

## Code Quality

- Prettier config: single quotes, no semicolons, 100-char line width, trailing commas in ES5 positions
- Import order: Node built-ins → third-party → internal `@/` alias → relative `./`
- No barrel files (`index.ts` re-exporting everything) — import directly from source file
- One component per file — no multiple exports from a single component file
- Constants in SCREAMING_SNAKE_CASE at file top: `const EMBEDDING_BATCH_SIZE = 100`

## Monitoring

- Log all Claude API calls with token counts — cost visibility is non-negotiable
- The `/api/health` route must check real Supabase connectivity and report latency in ms
- After every n8n ingestion run: log total emails retrieved, classified, embedded, any errors
