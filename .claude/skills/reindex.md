---
name: reindex
description: Find emails with null vector embeddings and regenerate them using OpenAI text-embedding-3-small. Use when asked to reindex, fix missing embeddings, or after ingestion reports embedding failures.
allowed-tools: Read, Write, Bash, Glob
---

# /reindex — Regenerate Missing Embeddings

Current missing embeddings: !`echo "Query Supabase: SELECT count(*) FROM emails WHERE embedding IS NULL"`

## What this skill does

Queries Supabase for all emails where `embedding IS NULL`.
Generates OpenAI text-embedding-3-small embeddings in batches of 100.
Upserts the embedding column for each affected email.
Reports total fixed and estimated cost.

## Implementation

Create and run `scripts/reindex.ts`:

```typescript
import { createServerClient } from '@/lib/supabase/server'
import { generateEmbeddings, EMBEDDING_BATCH_SIZE } from '@/lib/search/embeddings'

async function reindex() {
  const supabase = createServerClient()
  let totalFixed = 0
  let offset = 0

  while (true) {
    const { data: emails, error } = await supabase
      .from('emails')
      .select('id, subject, body_text')
      .is('embedding', null)
      .range(offset, offset + EMBEDDING_BATCH_SIZE - 1)

    if (error) throw error
    if (!emails || emails.length === 0) break

    console.log(`Processing batch: ${emails.length} emails (offset ${offset})`)

    const results = await generateEmbeddings(
      emails.map(e => ({
        id: e.id,
        text: `${e.subject ?? ''}\n\n${e.body_text ?? ''}`
      }))
    )

    const { error: upsertError } = await supabase
      .from('emails')
      .upsert(
        results.map(r => ({ id: r.id, embedding: r.embedding })),
        { onConflict: 'id' }
      )

    if (upsertError) {
      console.error('Upsert error:', upsertError)
    } else {
      totalFixed += emails.length
      console.log(`Fixed: ${totalFixed} total`)
    }

    offset += EMBEDDING_BATCH_SIZE
  }

  console.log(`\nReindex complete. Total emails reindexed: ${totalFixed}`)
}

reindex().catch(console.error)
```

Run: `npx tsx scripts/reindex.ts`

## Rules

- Batch size is always `EMBEDDING_BATCH_SIZE` (100) — never modify this per-run
- Truncate text to 8,191 tokens before embedding (handled in `generateEmbeddings`)
- Log cost estimate after completion: `tokens × $0.02 / 1,000,000`
- If more than 5,000 emails need reindexing: run in stages of 1,000 with breaks to avoid rate limits
- Never overwrite an existing non-null embedding during reindex
