# Ingestion Rules — ElevateX Email Archive
# Scope: lib/ingestion/**, n8n-workflows/**, scripts/**

## Graph API pagination — non-negotiable

Every call to list messages from the Graph API MUST follow `@odata.nextLink` in a loop until it is `undefined`.

Correct pattern:
```typescript
const GRAPH_MESSAGES_URL = `https://graph.microsoft.com/v1.0/users/${mailbox}/messages?$top=200&$select=id,subject,from,toRecipients,bodyPreview,body,receivedDateTime,conversationId,hasAttachments`

let url: string | undefined = GRAPH_MESSAGES_URL
let totalRetrieved = 0

while (url) {
  const response = await graphGet(url, token)
  const messages: GraphMessage[] = response.value ?? []

  await processAndUpsert(messages)
  totalRetrieved += messages.length

  url = response['@odata.nextLink']
  console.log(`Page complete. Total retrieved: ${totalRetrieved}`)
}

console.log(`Ingestion complete for ${mailbox}. Total: ${totalRetrieved}`)
```

Never:
- Check `nextLink` once and then stop
- Assume one API call retrieves all messages
- Use a fixed page count or hardcoded limit on the number of loop iterations

## Rate limit handling

On `HTTP 429 Too Many Requests`:
1. Read the `Retry-After` header value (it is in seconds)
2. Wait exactly `Retry-After * 1000` milliseconds
3. Retry the same request
4. If no `Retry-After` header present: wait 5 seconds, then 10, then 20 (exponential backoff)
5. Log every rate limit hit: `console.warn(\`Graph API rate limited on ${mailbox}. Waiting ${retryAfter}s\`)`

## Idempotency — always upsert, never insert

Every write to the `emails` table must use:
```typescript
await supabase
  .from('emails')
  .upsert(emailRecord, { onConflict: 'message_id' })
```

Never use `.insert()` for emails. If the same email is processed twice (from a retry, a re-run, or a duplicate in the PST file), the upsert on `message_id` ensures no duplicate rows are created.

Test idempotency explicitly: run the pipeline twice, verify row count is identical both times.

## Embedding batching — the cardinal rule

`EMBEDDING_BATCH_SIZE = 100` — this constant must be defined in `lib/search/embeddings.ts` and imported everywhere.

Never call `openai.embeddings.create()` inside a per-email loop. This pattern is a critical cost bug:

```typescript
// WRONG — 50,000 emails = 50,000 API calls
for (const email of emails) {
  const embedding = await openai.embeddings.create({ input: email.body_text })
}

// CORRECT — 50,000 emails = 500 API calls
const batches = chunk(emails, EMBEDDING_BATCH_SIZE)
for (const batch of batches) {
  const response = await openai.embeddings.create({
    model: 'text-embedding-3-small',
    input: batch.map(e => truncateToTokens(`${e.subject}\n\n${e.body_text}`, 8191))
  })
  // map response.data[i].embedding back to batch[i].id
}
```

## Haiku classification — strict value validation

Only store `HR`, `Sales`, `Ops`, `Finance`, or `null` in the `department` column.

```typescript
const VALID_DEPARTMENTS = ['HR', 'Sales', 'Ops', 'Finance']
const rawResponse = response.content[0].text.trim()
const department = VALID_DEPARTMENTS.includes(rawResponse) ? rawResponse : null

if (!VALID_DEPARTMENTS.includes(rawResponse) && rawResponse !== 'null') {
  console.warn(`Unexpected classification response: "${rawResponse}" for email ${email.id}`)
}
```

## Logging requirements after every ingestion run

```
Graph API ingestion complete for [mailbox]:
  Pages fetched: N
  Total emails retrieved: N
  Upserted to Supabase: N
  Classified (department set): N
  Embedded (vector generated): N
  Errors: N (list message_ids if any)
```
