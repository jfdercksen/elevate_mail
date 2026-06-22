---
name: reclassify
description: Find emails with null or missing department tags and reclassify them using Claude Haiku. Use when asked to reclassify, fix missing department tags, or after ingestion reports classification failures.
allowed-tools: Read, Write, Bash
---

# /reclassify — Regenerate Missing Department Classifications

Current unclassified emails: !`echo "Query Supabase: SELECT count(*) FROM emails WHERE department IS NULL"`

## What this skill does

Queries Supabase for all emails where `department IS NULL`.
Runs Claude Haiku classification on `subject + body_preview` for each email.
Updates the department column for successfully classified emails.
Reports total fixed, breakdown by department, and remaining nulls.

## Implementation

Create and run `scripts/reclassify.ts`:

```typescript
import Anthropic from '@anthropic-ai/sdk'
import { createServerClient } from '@/lib/supabase/server'

const VALID_DEPARTMENTS = ['HR', 'Sales', 'Ops', 'Finance'] as const
const BATCH_SIZE = 50

async function reclassify() {
  const anthropic = new Anthropic()
  const supabase = createServerClient()
  const counts = { HR: 0, Sales: 0, Ops: 0, Finance: 0, null: 0 }
  let totalFixed = 0
  let offset = 0

  while (true) {
    const { data: emails } = await supabase
      .from('emails')
      .select('id, subject, body_preview')
      .is('department', null)
      .range(offset, offset + BATCH_SIZE - 1)

    if (!emails || emails.length === 0) break

    for (const email of emails) {
      const response = await anthropic.messages.create({
        model: 'claude-haiku-4-5-20251001',
        max_tokens: 10,
        system: 'Classify this email as exactly one of: HR, Sales, Ops, Finance. Reply with only the category name. If genuinely unclear, reply with: null',
        messages: [{
          role: 'user',
          content: `Subject: ${email.subject ?? '(no subject)'}\n\n${email.body_preview ?? ''}`
        }]
      })

      const raw = response.content[0].type === 'text' ? response.content[0].text.trim() : 'null'
      const dept = VALID_DEPARTMENTS.includes(raw as typeof VALID_DEPARTMENTS[number]) ? raw : null

      if (dept) {
        await supabase
          .from('emails')
          .update({ department: dept })
          .eq('id', email.id)

        counts[dept as keyof typeof counts]++
        totalFixed++
      } else {
        console.log(`Unexpected response for ${email.id}: "${raw}"`)
        counts.null++
      }
    }

    console.log(`Batch processed. Total fixed so far: ${totalFixed}`)
    offset += BATCH_SIZE
  }

  console.log('\nReclassify complete:')
  console.log(`  HR: ${counts.HR}`)
  console.log(`  Sales: ${counts.Sales}`)
  console.log(`  Ops: ${counts.Ops}`)
  console.log(`  Finance: ${counts.Finance}`)
  console.log(`  Still null (unclear): ${counts.null}`)
  console.log(`  Total fixed: ${totalFixed}`)
}

reclassify().catch(console.error)
```

Run: `npx tsx scripts/reclassify.ts`

## Rules

- Only set department to: HR, Sales, Ops, Finance, or leave as null — never any other value
- Log the first 5 classification responses as a sanity check before processing the full set
- If more than 20% of a batch returns unexpected responses, pause and report — the prompt may need adjustment
- Never overwrite an existing non-null department value during reclassify
