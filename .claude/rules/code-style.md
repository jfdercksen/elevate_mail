# Code Style Rules — ElevateX Email Archive
# Scope: all files (global — loads every session)

## TypeScript

- `strict: true` in tsconfig.json — never disable this
- No `any` type — use `unknown` and narrow with type guards or predicates
- No `as unknown as X` casting — fix the type properly
- All function parameters explicitly typed — no implicit `any` from missing types
- All function return types explicitly typed for public API functions in `lib/`
- Database row type defined in `lib/supabase/types.ts` — use it everywhere:
  ```typescript
  export type Email = {
    id: string
    message_id: string
    source: 'graph' | 'pst'
    mailbox: string
    subject: string | null
    sender_email: string | null
    sender_name: string | null
    recipients: Record<string, unknown>[] | null
    body_text: string | null
    body_preview: string | null
    department: 'HR' | 'Sales' | 'Ops' | 'Finance' | null
    received_at: string | null
    thread_id: string | null
    has_attachments: boolean
    embedding: number[] | null
    created_at: string
  }
  ```

## Naming conventions

- React components: `PascalCase` — `SearchBar.tsx`, `EmailViewer.tsx`, `DeptFilter.tsx`
- Utility functions: `camelCase` — `generateEmbeddings`, `classifyEmail`, `searchEmails`
- Database column names: `snake_case` (enforced by Postgres)
- TypeScript types matching DB: `PascalCase` — `type Email`, `type Department`
- Constants: `SCREAMING_SNAKE_CASE` — `const EMBEDDING_BATCH_SIZE = 100`
- n8n workflow files: `kebab-case` — `graph-api-ingestion.json`
- Supabase migration files: `NNN_description.sql` — `001_initial_schema.sql`

## File organisation

- One component per file — no multiple component exports from a single file
- No barrel files — never create `index.ts` that re-exports from multiple sources. Import directly:
  ```typescript
  // Wrong:
  import { generateEmbeddings } from '@/lib/search'
  // Correct:
  import { generateEmbeddings } from '@/lib/search/embeddings'
  ```
- Test files co-located with source:
  - `lib/search/embeddings.ts` → `lib/search/embeddings.test.ts`
  - `lib/ingestion/graph-client.ts` → `lib/ingestion/graph-client.test.ts`

## Import order

```typescript
// 1. Node built-ins
import { readFileSync } from 'fs'

// 2. Third-party packages
import Anthropic from '@anthropic-ai/sdk'
import OpenAI from 'openai'

// 3. Internal aliases
import { createServerClient } from '@/lib/supabase/server'
import type { Email } from '@/lib/supabase/types'

// 4. Relative imports
import { classifyEmail } from './classifier'
```

## Comments

- No comments explaining WHAT the code does — code should be self-explanatory
- Only add a comment when the WHY is non-obvious:
  - Hidden constraints
  - Non-obvious invariants
  - Workarounds for specific external bugs
- Acceptable: `// Graph API returns ISO 8601 — convert to UTC offset for Supabase timestamptz`
- Not acceptable: `// Loop through emails` or `// Call the classifier`

## Prettier config (do not change)

```json
{
  "singleQuote": true,
  "semi": false,
  "tabWidth": 2,
  "printWidth": 100,
  "trailingComma": "es5"
}
```
