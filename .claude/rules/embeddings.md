# Embeddings Rules — ElevateX Email Archive
# Scope: lib/search/**

## Always use the HNSW index — never sequential scan

The `emails` table has an HNSW index on `embedding` with `vector_cosine_ops`:
```sql
create index on emails using hnsw (embedding vector_cosine_ops)
  with (m = 16, ef_construction = 64);
```

This index is used automatically by Postgres when you run:
```sql
SELECT * FROM emails ORDER BY embedding <=> $1 LIMIT 20;
```

The index will NOT be used if:
- You add a `WHERE` clause that the planner cannot satisfy using the index (e.g. `WHERE embedding IS NOT NULL` may or may not use it — verify with EXPLAIN)
- You query without a `LIMIT` clause

Always check the query plan when adding new vector search queries:
```sql
EXPLAIN SELECT id FROM emails ORDER BY embedding <=> '[0.1,0.2,...]'::vector LIMIT 20;
```
Expected output should include `Index Scan using emails_embedding_idx`.

## Batch all embedding calls

The constant `EMBEDDING_BATCH_SIZE = 100` is defined in `lib/search/embeddings.ts`. Import it:
```typescript
import { EMBEDDING_BATCH_SIZE } from '@/lib/search/embeddings'
```

Never hardcode `100` anywhere else — use the constant.

Rules for batching:
- Accumulate `EMBEDDING_BATCH_SIZE` items, then call once
- If you have fewer than `EMBEDDING_BATCH_SIZE` items, call once with the smaller batch (do not wait to fill it)
- Never call the embedding API inside a `for` loop or `.forEach()` — always accumulate first

## Token limit — always truncate before embedding

OpenAI text-embedding-3-small maximum input: **8,191 tokens**.

Long emails will silently truncate at the API level if not handled first. Always truncate explicitly:

```typescript
const MAX_TOKENS = 8191

function prepareTextForEmbedding(subject: string | null, bodyText: string | null): string {
  const combined = `${subject ?? ''}\n\n${bodyText ?? ''}`
  // Rough approximation: 1 token ≈ 4 characters
  const maxChars = MAX_TOKENS * 4
  return combined.length > maxChars ? combined.slice(0, maxChars) : combined
}
```

Note: Character-based truncation is an approximation. For production precision, use a tokeniser like `tiktoken`. For MVP, character-based is acceptable.

## Cache embeddings — never recompute without reason

If `embedding IS NOT NULL` for an email, do not regenerate it during normal ingestion.
The upsert on `message_id` will update other fields but must preserve the existing embedding:

```typescript
await supabase.from('emails').upsert(
  { ...emailFields, embedding: generatedEmbedding },
  { onConflict: 'message_id', ignoreDuplicates: false }
)
```

The `/reindex` skill is the authorised way to regenerate embeddings — and only for emails where `embedding IS NULL`.

## Hybrid search weight constants

These weights are defined in `lib/search/hybrid-search.ts`:
```typescript
const SEMANTIC_WEIGHT = 0.7  // pgvector cosine similarity
const KEYWORD_WEIGHT = 0.3   // Postgres FTS ts_rank
```

Do not change these values without:
1. Documenting the change in `DECISIONS.md` with a new entry
2. Testing the new weights against at least 20 real queries and comparing results to the previous weights

## Cost logging

After every batch embedding call:
```typescript
const estimatedCost = (response.usage.total_tokens / 1_000_000) * 0.02
console.log(`Embeddings batch: ${response.usage.total_tokens} tokens — est. cost: $${estimatedCost.toFixed(6)}`)
```
