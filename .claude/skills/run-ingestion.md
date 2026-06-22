---
name: run-ingestion
description: Trigger the Microsoft Graph API email ingestion workflow in n8n for a specific mailbox. Use when asked to pull new emails, run ingestion, sync a mailbox, or ingest from Microsoft 365.
allowed-tools: Bash, Read
argument-hint: mailbox email address (e.g. shared-archive@elevate.co.za)
---

# /run-ingestion — Trigger Graph API Email Ingestion

Current email count before ingestion: !`echo "Check Supabase emails table count before triggering"`
Last ingestion run: !`git log --oneline --grep="ingestion" -3 2>/dev/null || echo "No ingestion commits found"`

## Step 1 — Confirm the mailbox

If no mailbox email address was provided as an argument, ask before proceeding:
"Which mailbox should I ingest? Please provide the full email address."

Never trigger ingestion without a specific mailbox confirmed.

## Step 2 — Trigger the n8n workflow

```bash
curl -s -X POST "https://aiautomata.co.za/api/v1/workflows/{WORKFLOW_ID}/execute" \
  -H "X-N8N-API-KEY: $N8N_API_KEY" \
  -H "Content-Type: application/json" \
  -d "{\"data\": {\"mailbox\": \"[MAILBOX_EMAIL]\"}}"
```

Replace `{WORKFLOW_ID}` with the ID from `n8n-workflows/graph-api-ingestion.json`.

Capture the execution ID from the response.

## Step 3 — Poll workflow status

Poll every 15 seconds until status is `success` or `error`:

```bash
curl -s "https://aiautomata.co.za/api/v1/executions/{EXECUTION_ID}" \
  -H "X-N8N-API-KEY: $N8N_API_KEY" | python3 -c "
import sys, json
d = json.load(sys.stdin)
print(f'Status: {d.get(\"status\")}')
print(f'Started: {d.get(\"startedAt\")}')
print(f'Finished: {d.get(\"stoppedAt\")}')
"
```

## Step 4 — Report completion

After workflow completes successfully, query Supabase for results:
```sql
SELECT
  count(*) AS total_emails,
  count(*) FILTER (WHERE mailbox = '[MAILBOX_EMAIL]') AS this_mailbox,
  count(*) FILTER (WHERE embedding IS NOT NULL AND mailbox = '[MAILBOX_EMAIL]') AS embedded,
  count(*) FILTER (WHERE department IS NOT NULL AND mailbox = '[MAILBOX_EMAIL]') AS classified
FROM emails;
```

Report:
- Emails retrieved from Graph API (from workflow execution log)
- Emails now in Supabase for this mailbox
- Embeddings complete: Y/N
- Department tags complete: Y/N
- Any errors in workflow execution

## Rules

- Always confirm mailbox email before triggering
- Never trigger during active development sessions — heavy inserts may cause table contention
- If workflow returns error status: check n8n execution log for the specific failure
- After completion: run `/reindex` if `embedded < total_emails`, run `/reclassify` if `classified < total_emails`
