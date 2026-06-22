# Workflow — ElevateX Email Archive
## Ai Dynamic Advisory | Build Workflow

---

## 7-Step Build Workflow

Follow this for every task before merging to main:

### Step 1 — Write
Implement the feature or fix. Reference `IMPLEMENTATION_WORKFLOW.md` for the specific task instructions.
Reference `technical-defaults.md` for stack-specific rules.

### Step 2 — Review
```
@code-reviewer review [file or directory path]
```
The code-reviewer has persistent memory of this codebase. It gets smarter every session.
Wait for APPROVED or a list of issues before proceeding.

### Step 3 — QA Unit
```
@qa-unit write tests for [file path]
```
Generates Vitest tests. Mocks Anthropic SDK, OpenAI SDK, Supabase client.
Never makes real API calls. Does not modify source files.

Run tests after generation:
```bash
npm test
```

If tests pass:
```bash
touch /tmp/tests-passed
```

### Step 4 — Fix
Apply all findings from code-reviewer and qa-unit.
For every fix, add to `.claude/rules/no-bad-patterns.md` if it's a pattern that could recur.

### Step 5 — Build Check
```bash
npm run build
npx tsc --noEmit
```
Both must pass cleanly. Fix any TypeScript errors before proceeding.

### Step 6 — Ship
```bash
git checkout main
git merge feature/[task-name]
git push origin main
# Deploy to production — see deployment section below
```

### Step 7 — Adversarial Review (post-ship)
```
@code-auditor review what was just shipped
```
Spawned AFTER the code-reviewer has approved and the feature is live.
The code-auditor assumes implementations are wrong and tries to break them.
Focus areas for this project: Graph API nextLink, embedding batching, RLS gaps, idempotency.

---

## Research Workflow

Before implementing anything that uses an unfamiliar API or pattern:

```
@research [specific question about the API or pattern]
```

The research agent will:
1. Search for current official documentation
2. Fetch the relevant doc pages
3. Return a concrete implementation recommendation

Use this before touching: Microsoft Graph API endpoints, pgvector HNSW configuration, libpff Python API, Claude tool use patterns, Supabase RLS policies.

Never implement from memory for fast-moving APIs — always fetch docs first.

---

## Git Workflow

**Branch naming:**
```
feature/[task-description]    # new features
fix/[bug-description]         # bug fixes
chore/[task-description]      # maintenance (docs, deps, config)
```

**Commit message format:**
```
feat: [description]     # new feature
fix: [description]      # bug fix
chore: [description]    # maintenance
test: [description]     # test additions
docs: [description]     # documentation only
```

**Daily flow:**
```bash
# Start work
git checkout -b feature/task-0-1-supabase-schema

# Develop locally
npm run dev

# Test
npm test && touch /tmp/tests-passed

# Stage only relevant files — never git add .
git add supabase/migrations/001_initial_schema.sql
git add supabase/migrations/002_search_function.sql

# Commit
git commit -m "feat: add emails table schema and search_emails() function"

# Merge to main
git checkout main
git merge feature/task-0-1-supabase-schema

# Deploy
git push origin main
```

**Never:**
- `git add .` or `git add -A` — stage files explicitly
- Commit with failing tests — the commit gate hook will block it
- Edit `.env` files directly — the PreToolUse hook will block it

---

## Production Deployment

**If deploying to VPS (SSH):**
```bash
ssh user@vps-ip
cd /var/www/elevate-x-email-archive
git pull origin main
npm ci
npm run build
pm2 restart elevate-x-email-archive
```

**If deploying to Vercel:**
```bash
vercel --prod
```

**After every deploy — verify:**
```bash
curl https://[production-url]/api/health
# Expected: {"status":"ok","db_latency_ms":N}
```

If health check returns anything other than `status: ok`, roll back immediately:
```bash
git revert HEAD
git push origin main
# Redeploy the previous version
```

---

## Testing Approach

**Unit tests:** Vitest — run with `npm test`
- Test files co-located with source: `lib/search/embeddings.test.ts`
- All external SDKs mocked — no real API calls in tests
- Required mocks: Anthropic SDK, OpenAI SDK, Supabase client

**Integration test (manual):** `scripts/verify-pipeline.ts`
- Inserts 10 synthetic emails
- Verifies embeddings and classification
- Runs search_emails() SQL function
- Confirms results return in correct order
- Cleans up test data

**End-to-end (before production deploy):**
- 10 real search queries with real ingested data
- Verify results are relevant and ordered correctly
- Run `/security-check` — must pass before any deploy

---

## Ingestion Workflow

**Trigger Graph API ingestion (n8n):**
```
/run-ingestion [mailbox@elevate.co.za]
```

**Fix missing embeddings after ingestion:**
```
/reindex
```

**Fix missing department tags after ingestion:**
```
/reclassify
```

**PST import (one-time, run on local machine):**
```bash
python3 scripts/parse-pst.py \
  --pst /path/to/archive.pst \
  --webhook $N8N_WEBHOOK_PST_URL \
  --secret $N8N_WEBHOOK_SECRET
```
Monitor progress: the script logs every 1,000 emails. If interrupted, restart — it resumes from state file.

---

## Weekly Maintenance

Run these every week during the 30-day post-launch period:

```
/audit              # 9-category health check
/reindex            # Fix any new null embeddings
/reclassify         # Fix any new null department tags
```

Review Anthropic API spend — expected R820–R1,640/month at normal usage. Alert if >R2,000.
