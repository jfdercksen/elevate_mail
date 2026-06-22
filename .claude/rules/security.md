# Security Rules — ElevateX Email Archive
# Scope: app/api/**, middleware.ts, lib/supabase/**

## Secret protection — non-negotiable

These variables contain secrets and must NEVER appear in `NEXT_PUBLIC_` vars or client components:

| Variable | Risk if exposed |
|---|---|
| `SUPABASE_SERVICE_ROLE_KEY` | Full database access, bypasses RLS — rotate immediately if exposed |
| `ANTHROPIC_API_KEY` | Unlimited Claude API charges |
| `OPENAI_API_KEY` | Unlimited OpenAI charges |
| `GRAPH_CLIENT_SECRET` | Full access to ElevateX Microsoft 365 mailboxes |
| `N8N_API_KEY` | Full control of all n8n workflows at aiautomata.co.za |

Only `NEXT_PUBLIC_SUPABASE_URL` and `NEXT_PUBLIC_SUPABASE_ANON_KEY` are browser-safe.

If any of the above appear in a `NEXT_PUBLIC_` variable, in a client component, or committed to git: stop, rotate the key, and document the incident in KNOWN_ISSUES.md.

## Every API route must authenticate

```typescript
// This block must be at the top of every route handler, before any other logic
const supabase = createServerClient()
const { data: { user }, error: authError } = await supabase.auth.getUser()
if (authError || !user) {
  return NextResponse.json({ error: 'Unauthorized' }, { status: 401 })
}
```

The ONLY exception is `/api/health/route.ts` — it is intentionally public and returns no data.

## Supabase client rules

```typescript
// lib/supabase/server.ts — use in: API routes, server components, middleware
// Imports SUPABASE_SERVICE_ROLE_KEY (for internal writes) or anon key (for user-context reads)

// lib/supabase/client.ts — use ONLY in: 'use client' browser components
// Imports NEXT_PUBLIC_SUPABASE_ANON_KEY only
```

- Never import `lib/supabase/server.ts` in a file with `'use client'` at the top
- Never import `SUPABASE_SERVICE_ROLE_KEY` anywhere except `lib/supabase/server.ts`
- The service role key bypasses RLS — use it only for server-side internal operations

## Input validation — dept_filter

The `dept_filter` parameter must be validated server-side before it reaches any SQL function:

```typescript
const VALID_DEPARTMENTS = ['HR', 'Sales', 'Ops', 'Finance'] as const
type Department = typeof VALID_DEPARTMENTS[number]

if (dept_filter !== null && dept_filter !== undefined) {
  if (!VALID_DEPARTMENTS.includes(dept_filter as Department)) {
    return NextResponse.json(
      { error: 'Invalid dept_filter. Must be HR, Sales, Ops, or Finance.' },
      { status: 400 }
    )
  }
}
```

Never interpolate `dept_filter` directly into a SQL string. Always use Supabase parameterised RPC calls.

## Graph API token security

The Graph API token is acquired server-side in n8n. It must never:
- Be passed to the Next.js frontend
- Be logged in plaintext (log only that a token was acquired, not the token value)
- Be stored anywhere other than n8n's in-memory execution context

## .gitignore requirements

Must include (verify before any git commit):
```
.env
.env.local
.env.production
.env.staging
*.pem
*.key
```
