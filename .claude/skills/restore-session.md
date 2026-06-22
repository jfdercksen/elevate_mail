---
name: restore-session
description: Recover full context from the previous session. Use at the start of any new chat, when asked where we left off, what was in progress, what the current task is, or to continue from a previous session.
allowed-tools: Read, Bash, Glob
---

# /restore-session — ElevateX Email Archive Context Recovery

## Step 1 — Read session continuity files

Read these three files in full before reporting anything:
- `BUILD_STATUS.md` — current phase, task, blockers
- `KNOWN_ISSUES.md` — active bugs and blockers
- `DECISIONS.md` — architectural decisions already made (to avoid re-litigating them)

## Step 2 — Check git state

If a git repository exists, run:
!`git log --oneline -10 2>/dev/null || echo "No git repository yet — run: git init"`
!`git status --short 2>/dev/null`
!`git branch --show-current 2>/dev/null`
!`git stash list 2>/dev/null`

If the commands above print "No git repository yet", skip to Step 3.

## Step 3 — Check email data status (if Supabase MCP available)

Run this query via Supabase MCP:
```sql
SELECT
  count(*)                                              AS total_emails,
  count(*) FILTER (WHERE embedding IS NOT NULL)         AS embedded,
  count(*) FILTER (WHERE department IS NOT NULL)        AS classified,
  count(*) FILTER (WHERE embedding IS NULL)             AS missing_embeddings,
  count(*) FILTER (WHERE department IS NULL)            AS missing_dept,
  max(received_at)                                      AS latest_email_date,
  count(DISTINCT mailbox)                               AS mailboxes_ingested
FROM emails;
```

If Supabase MCP is not available, note: "Supabase MCP not connected — email counts unavailable."

## Step 4 — Check for recent changes

!`git diff --stat HEAD~3 HEAD 2>/dev/null || echo "No commits yet."`

## Output format

Produce a structured recovery summary:

**Last session summary:**
[What was being worked on — from BUILD_STATUS.md session notes]

**Current phase:** [from BUILD_STATUS.md]
**Current task:** [from BUILD_STATUS.md]
**Current branch:** [from git]

**Active blockers:** [from KNOWN_ISSUES.md — or "None" if table is empty]

**Data status:** [from Supabase query]
- Total emails: N
- Embedded: N (N%)
- Classified: N (N%)
- Missing embeddings: N
- Missing department tags: N

**Recent code changes:** [from git diff stat]

**Recommended next action:**
[Specific task to pick up — phrased as a concrete action, not a vague suggestion]
