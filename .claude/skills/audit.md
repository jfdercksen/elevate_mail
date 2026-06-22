---
name: audit
description: Run a 9-category parallel codebase health check. Use when asked to audit, do a health check, check the codebase, find issues across the project, or verify quality before a milestone.
allowed-tools: Read, Glob, Grep, Bash
context: fork
agent: Explore
---

# /audit — ElevateX Email Archive Health Check

Current git status: !`git status --short`
Recent changes: !`git log --oneline -5`
TypeScript files: !`find . -name "*.ts" -o -name "*.tsx" | grep -v node_modules | grep -v .next | wc -l`

Run all 9 checks. Report health score and top 3 priority fixes.

---

## Check 1 — Build and type errors
```bash
npm run build 2>&1 | tail -30
npx tsc --noEmit 2>&1 | head -30
```
PASS: zero errors. FAIL: list each error with file:line.

## Check 2 — Dead code
Find TypeScript exports that are defined but never imported anywhere else:
- Grep for `export function` and `export const` in `lib/`
- Verify each is imported in at least one other file
- Flag any exported symbol with zero imports

## Check 3 — Security gaps
- `grep -r "NEXT_PUBLIC_ANTHROPIC\|NEXT_PUBLIC_OPENAI\|NEXT_PUBLIC_SUPABASE_SERVICE\|NEXT_PUBLIC_GRAPH" . --include="*.ts" --include="*.tsx" | grep -v node_modules`
- `grep -rL "getUser\|getSession" app/api/ --include="route.ts"` (unauthenticated routes)
- `grep -r "sk-\|service_role" . --include="*.ts" --include="*.tsx" | grep -v node_modules | grep -v "server.ts"` (hardcoded secrets)

## Check 4 — Test coverage
- Find all files in `lib/` — check each has a `.test.ts` sibling
- Find all `app/api/*/route.ts` files — check each has a corresponding test
- List any file in lib/ or app/api/ with no test

## Check 5 — Dependency health
```bash
npm outdated 2>/dev/null | head -20
npm audit --audit-level=high 2>/dev/null | tail -10
```

## Check 6 — Embedding and ingestion performance
- Search for `openai.embeddings.create` inside a `for` loop or `.map()` — this is a per-email call (critical cost bug)
- Search for `anthropic.messages.create` inside a loop on emails
- Search for `.insert(` on the emails table — should be `.upsert(` everywhere

## Check 7 — Code quality
- `grep -r "any" --include="*.ts" --include="*.tsx" . | grep -v node_modules | grep -v ".d.ts"` (any types)
- `grep -r "catch.*{}" --include="*.ts" . | grep -v node_modules` (empty catch blocks)
- `grep -r "console.log" --include="*.ts" --include="*.tsx" . | grep -v node_modules | grep -v "scripts/"` (debug logs in production code)

## Check 8 — Architecture
- Server components importing from `lib/supabase/client.ts` (should use `server.ts`)
- Business logic in `app/api/*/route.ts` files (routes should call `lib/` functions only)
- Any `fetch()` call directly in a component (should go through an API route)

## Check 9 — Documentation gaps
- `.env.example` exists and contains all variables from `.env.local`
- `n8n-workflows/*.json` files are present (workflows exported)
- `supabase/migrations/` has at minimum `001_initial_schema.sql` and `002_search_function.sql`
- `BUILD_STATUS.md` was updated in the last 7 days

---

## Output format

**Health score: N/9 checks passed**

Failed checks:
- Check N [name]: [specific issue] — [file:line] — [fix]

**Top 3 priority fixes (in order):**
1. [most critical]
2. [second]
3. [third]
