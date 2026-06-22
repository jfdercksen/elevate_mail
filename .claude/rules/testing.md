# Testing Rules — ElevateX Email Archive
# Scope: *.test.ts, *.test.tsx, *.spec.ts

## Framework

- Vitest only — no Jest, no Mocha
- Config in `vitest.config.ts` at project root
- Run all tests: `npm test` or `npx vitest run`
- Run single file: `npx vitest run lib/search/embeddings.test.ts`

## Test file location

Co-located with source — always next to the file being tested:
- `lib/search/embeddings.ts` → `lib/search/embeddings.test.ts`
- `lib/ingestion/graph-client.ts` → `lib/ingestion/graph-client.test.ts`
- `lib/agent/search-agent.ts` → `lib/agent/search-agent.test.ts`
- `app/api/search/route.ts` → `app/api/search/route.test.ts`

## Mandatory mocks

Every test file that imports from an external SDK must mock it. No real API calls in tests.

Required mocks:
```typescript
vi.mock('@anthropic-ai/sdk', ...) // if testing anything in lib/ingestion/ or lib/agent/
vi.mock('openai', ...)            // if testing anything in lib/search/embeddings.ts
vi.mock('@/lib/supabase/server', ...) // if testing API routes or lib/ that calls Supabase
```

See `.claude/agents/qa-unit.md` for the complete mock implementations.

## Ingestion-specific tests

Every ingestion function must be tested for:

**Pagination:**
```typescript
it('follows @odata.nextLink until undefined', async () => {
  // Mock: page 1 returns 200 messages + nextLink
  // Mock: page 2 returns 150 messages + no nextLink
  // Assert: 350 total messages returned
  // Assert: fetch called exactly twice
})
```

**Rate limiting:**
```typescript
it('waits Retry-After seconds on 429 response', async () => {
  // Mock: first call returns 429 with Retry-After: 3
  // Mock: second call returns 200
  // Assert: delay of 3000ms called before retry
})
```

**Idempotency:**
```typescript
it('uses upsert with onConflict message_id — never insert', async () => {
  // Assert: supabase.from('emails').upsert() called with { onConflict: 'message_id' }
  // Assert: .insert() never called
})
```

## Embedding-specific tests

```typescript
it('never calls embedding API per-email (always batched)', async () => {
  const emails = Array.from({ length: 250 }, (_, i) => ({ id: `${i}`, text: 'test' }))
  await generateEmbeddings(emails)
  // Assert: openai.embeddings.create called exactly 3 times (ceil(250/100))
  // Assert: never called 250 times
})
```

## API route tests

Every API route must have these three tests minimum:
1. `it('returns 401 when not authenticated', ...)` — mock Supabase user as null
2. `it('returns 400 on invalid input', ...)` — missing required fields, invalid dept_filter
3. `it('returns 200 with correct shape on valid input', ...)` — mock all dependencies

## Test naming

```typescript
describe('[module path]', () => {
  describe('[function name]', () => {
    it('[specific behaviour being tested]', async () => {
      // arrange
      // act
      // assert
    })
  })
})
```

Example: `describe('lib/search/hybrid-search', () => { describe('searchEmails', () => { it('returns empty array when no results', ...) }) })`

## Coverage requirement

Every function exported from `lib/` must have at least one test.
No untested utility functions shipped to production.
Coverage gaps found during review go into KNOWN_ISSUES.md with LOW severity.
