---
name: security-check
description: Scan the codebase for security vulnerabilities. Use before any production deploy, when asked to do a security review, when touching auth or API routes, or after adding new environment variables.
allowed-tools: Read, Glob, Grep, Bash
context: fork
agent: Explore
---

# /security-check — ElevateX Email Archive Security Scan

Run each check and report PASS or FAIL with specific file:line for every failure.

---

## Check 1 — Secrets in NEXT_PUBLIC_ variables

```bash
grep -r "NEXT_PUBLIC_ANTHROPIC\|NEXT_PUBLIC_OPENAI\|NEXT_PUBLIC_SUPABASE_SERVICE\|NEXT_PUBLIC_GRAPH\|NEXT_PUBLIC_N8N" \
  . --include="*.ts" --include="*.tsx" --include="*.env*" | grep -v node_modules
```
PASS: zero matches. FAIL: any match means a secret is browser-exposed — critical.

## Check 2 — Hardcoded credentials

```bash
grep -r "sk-proj\|sk-ant\|eyJhbGci\|service_role.*=.*ey" \
  . --include="*.ts" --include="*.tsx" --include="*.py" | grep -v node_modules | grep -v ".env"
```
PASS: zero matches. FAIL: any match is a hardcoded credential — critical.

## Check 3 — Unauthenticated API routes

Find all route.ts files that do NOT contain a session check:
```bash
grep -rL "getUser\|getSession\|auth.getUser" app/api/ --include="route.ts"
```
PASS: only `/api/health/route.ts` is listed (health check is intentionally public).
FAIL: any other route listed is missing auth — critical.

## Check 4 — Service role key in client code

```bash
grep -r "SUPABASE_SERVICE_ROLE_KEY\|service_role" \
  app/ components/ --include="*.tsx" --include="*.ts" | grep -v "server.ts"
```
PASS: zero matches outside `lib/supabase/server.ts`.
FAIL: any match means service role key is accessible in client code — critical.

## Check 5 — Graph API credentials in client components

```bash
grep -r "GRAPH_CLIENT_SECRET\|GRAPH_TENANT_ID\|GRAPH_CLIENT_ID" \
  app/ components/ --include="*.tsx" --include="*.ts"
```
PASS: zero matches. FAIL: Graph credentials reachable from browser — critical.

## Check 6 — n8n webhook unprotected

Check `n8n-workflows/pst-ingestion.json` — the webhook node must require a header named `X-Webhook-Secret`.
Also check: `N8N_WEBHOOK_SECRET` is referenced in environment configuration, not hardcoded.

## Check 7 — SQL injection via dept_filter

Find the `/api/search/route.ts` — verify `dept_filter` is validated against an allowlist before being passed to the SQL function:
```typescript
const VALID_DEPARTMENTS = ['HR', 'Sales', 'Ops', 'Finance']
if (dept_filter && !VALID_DEPARTMENTS.includes(dept_filter)) { ... }
```
PASS: validation is present. FAIL: dept_filter passed to SQL without validation — high.

## Check 8 — server.ts not imported in client components

```bash
grep -r "from.*lib/supabase/server\|require.*lib/supabase/server" \
  components/ app/ --include="*.tsx" | grep -v "server.ts\|route.ts\|layout.tsx\|page.tsx"
```
PASS: zero matches in client component files.

## Check 9 — .env.local not tracked in git

```bash
git ls-files .env.local .env .env.production 2>/dev/null
```
PASS: zero files listed (these should be in .gitignore).
FAIL: any .env file is git-tracked — medium severity.

---

## Output format

For each check: **PASS** or **FAIL: [file:line] — [severity] — [fix]**

**Overall verdict:**
- SAFE TO DEPLOY — all checks pass
- DO NOT DEPLOY — list every FAIL that blocks deployment

Critical failures (1, 2, 3, 4, 5) block deployment entirely.
High failures (6, 7, 8) should be fixed before deploy.
Medium failures (9) should be fixed but do not block deploy.
