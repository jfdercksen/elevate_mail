---
name: add-api-route
description: Create a new Next.js App Router API route with Supabase auth check, input validation, and error handling. Use when asked to add an API endpoint, create a backend route, or add a new route handler.
allowed-tools: Read, Write, Glob
argument-hint: HTTP method and route path (e.g. "POST /api/threads/summarise" or "GET /api/stats")
---

# /add-api-route — Create Next.js API Route

Existing API routes: !`find app/api -name "route.ts" 2>/dev/null | sort || echo "app/api directory not found yet"`

## Step 1 — Parse the argument

Extract from the argument:
- HTTP method (GET, POST, PUT, DELETE, PATCH)
- Route path (e.g. `/api/threads/[id]/summarise`)
- Any dynamic segments (e.g. `[id]`)

## Step 2 — Create directory and file

Create `app/api/[path]/route.ts` matching the route structure.

## Route template

```typescript
import { NextRequest, NextResponse } from 'next/server'
import { createServerClient } from '@/lib/supabase/server'

export async function [METHOD](
  request: NextRequest
  // For dynamic routes, add: { params }: { params: { id: string } }
) {
  // Auth check — required on every route except /api/health
  const supabase = createServerClient()
  const { data: { user }, error: authError } = await supabase.auth.getUser()
  if (authError || !user) {
    return NextResponse.json({ error: 'Unauthorized' }, { status: 401 })
  }

  try {
    // Input validation
    // For POST: const body = await request.json()
    // Validate required fields and types here

    // Business logic — call lib/ functions only, never inline logic here
    // const result = await someLibFunction(params)

    return NextResponse.json({ data: result }, { status: 200 })
  } catch (error) {
    console.error('[route-name] error:', error)
    return NextResponse.json({ error: 'Internal server error' }, { status: 500 })
  }
}
```

## Step 3 — Output

Report:
- File created: `app/api/[path]/route.ts`
- Test command: `curl -X [METHOD] http://localhost:3000/api/[path] -H "Content-Type: application/json" -d '...'`

## Rules

- Every route must check Supabase session before any other logic
- `/api/health` is the only intentionally unauthenticated route
- Business logic goes in `lib/` — routes are thin wrappers that validate input and call lib functions
- Never catch errors silently — always `console.error('[route-name]:', error)`
- Always return `{ data: ... }` on success or `{ error: '...' }` on failure — never inconsistent shapes
- Validate `dept_filter` values against the allowlist if the route accepts a department filter
