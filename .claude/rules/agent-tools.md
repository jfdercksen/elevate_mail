# Agent Tools Rules — ElevateX Email Archive
# Scope: lib/agent/**

## Tool names must match Supabase function names exactly

The Claude Sonnet agent uses two tools. Their names must match the Supabase RPC function names:

| Tool name in Claude schema | Supabase call |
|---|---|
| `search_emails` | `supabase.rpc('search_emails', {...})` |
| `get_thread` | `supabase.from('emails').select(...).eq('thread_id', id)` |

If you rename a tool in the Claude schema, update the corresponding Supabase call in the same commit.

## Tool schemas — correct definitions

```typescript
// search_emails — query is required, everything else optional
{
  name: 'search_emails',
  description: 'Search the email archive using hybrid semantic + keyword search. Returns emails ordered by relevance.',
  input_schema: {
    type: 'object' as const,
    properties: {
      query: {
        type: 'string',
        description: 'Natural language search query. Be specific — the search understands intent.'
      },
      dept_filter: {
        type: 'string',
        enum: ['HR', 'Sales', 'Ops', 'Finance'],
        description: 'Optional: filter results to one department only.'
      },
      limit: {
        type: 'number',
        description: 'Maximum number of results to return. Default: 10. Max: 20.'
      }
    },
    required: ['query']
  }
}

// get_thread — thread_id is required
{
  name: 'get_thread',
  description: 'Retrieve all emails in a conversation thread in chronological order.',
  input_schema: {
    type: 'object' as const,
    properties: {
      thread_id: {
        type: 'string',
        description: 'The thread_id field from a search result email.'
      }
    },
    required: ['thread_id']
  }
}
```

## Validate tool input before calling Supabase

Never pass raw tool input directly to Supabase. Always validate first:

```typescript
function handleSearchEmails(input: unknown): SearchEmailsInput {
  if (typeof input !== 'object' || input === null) throw new Error('Invalid input')
  const { query, dept_filter, limit } = input as Record<string, unknown>

  if (typeof query !== 'string' || query.trim().length === 0) {
    throw new Error('query must be a non-empty string')
  }
  if (dept_filter !== undefined && dept_filter !== null) {
    if (!['HR', 'Sales', 'Ops', 'Finance'].includes(dept_filter as string)) {
      throw new Error('dept_filter must be HR, Sales, Ops, or Finance')
    }
  }

  return {
    query: query.trim(),
    dept_filter: dept_filter as Department | null ?? null,
    limit: typeof limit === 'number' ? Math.min(limit, 20) : 10
  }
}
```

## Empty result handling

When `search_emails` returns an empty array, return a helpful message — never throw:

```typescript
if (results.length === 0) {
  return {
    type: 'tool_result',
    tool_use_id: toolUseId,
    content: 'No emails found matching this query. The user may want to try different search terms or remove the department filter.'
  }
}
```

## Token usage logging — mandatory

After every `anthropic.messages.create()` call, log token usage:

```typescript
const response = await anthropic.messages.create({ ... })
console.log(`Claude Sonnet: ${response.usage.input_tokens} in / ${response.usage.output_tokens} out`)
```

This is non-negotiable. Cost visibility is a first-class requirement from day one.

## Context window protection

Maximum tool call rounds: 3. Enforce with a counter:

```typescript
let rounds = 0
const MAX_ROUNDS = 3

while (response.stop_reason === 'tool_use' && rounds < MAX_ROUNDS) {
  rounds++
  // process tool calls...
}
```

Before passing email bodies as tool results to Claude, truncate to 2,000 characters:
```typescript
const truncatedBody = email.body_text
  ? email.body_text.slice(0, 2000) + (email.body_text.length > 2000 ? '...' : '')
  : ''
```

If `get_thread` returns more than 20 emails: pass only the 10 most recent emails and a note:
`"[Note: Thread has N total emails. Showing the 10 most recent.]"`

## System prompt — static only

The system prompt in `lib/agent/search-agent.ts` must be a hardcoded string constant:

```typescript
const SYSTEM_PROMPT = `You are a helpful search assistant for the ElevateX email archive. 
You have access to tools to search emails and retrieve email threads. 
Always cite specific emails by referencing their subject and sender when answering questions.
Department context: HR (human resources), Sales (revenue and pipeline), Ops (operations), Finance (budgets and accounting).`
```

Never inject user input into the system prompt. User content goes in the user message only.
