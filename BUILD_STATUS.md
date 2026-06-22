# Build Status — ElevateX Email Archive

> Update at the END of every work session before closing Claude Code.
> This is the first file Claude reads at the start of every new chat.

## Current State

| Field | Value |
|---|---|
| **Current Phase** | Phase 0 — Foundation |
| **Current Task** | Task 0.1 — Supabase Schema |
| **Current Branch** | main |
| **Last Updated** | 2026-06-22 |
| **Last Updated By** | Developer |

## Phase Progress

| Phase | Status | Production Deploy | Sign-off |
|---|---|---|---|
| Phase 0 — Foundation | ⏳ Not started | — | — |
| Phase 1 — Ingestion Pipeline | ⏳ Not started | — | — |
| Phase 2 — Search Layer | ⏳ Not started | — | — |
| Phase 3 — UI | ⏳ Not started | — | — |
| Phase 4 — Deploy and Verify | ⏳ Not started | — | — |

Status key: ✅ Complete | 🔄 In Progress | ⏳ Not started | ❌ Blocked

## Current Phase Detail

### Completed Tasks
- [ ] Task 0.1 — Supabase schema migrations (emails table + indexes)
- [ ] Task 0.2 — Next.js project structure and directory scaffold
- [ ] Task 0.3 — Supabase client setup (server.ts + client.ts)
- [ ] Task 0.4 — Health check route live at /api/health
- [ ] Task 0.5 — Environment variable verification script

### In Progress
None yet — project not started.

### Blockers
None currently. See KNOWN_ISSUES.md.

---

## Pre-Build Checklist

### Azure AD App Registration
- [ ] App registered at portal.azure.com (name: "ElevateX Email Archive")
- [ ] Tenant ID copied → GRAPH_TENANT_ID
- [ ] Client ID copied → GRAPH_CLIENT_ID
- [ ] Client secret created and copied → GRAPH_CLIENT_SECRET
- [ ] Mail.Read application permission added
- [ ] Admin consent granted (status shows "Granted for ElevateX")
- [ ] Token endpoint tested: POST to login.microsoftonline.com/{tenant}/oauth2/v2.0/token

### Supabase
- [ ] Project URL confirmed → NEXT_PUBLIC_SUPABASE_URL
- [ ] Anon key confirmed → NEXT_PUBLIC_SUPABASE_ANON_KEY
- [ ] Service role key confirmed → SUPABASE_SERVICE_ROLE_KEY
- [ ] pgvector extension enabled (Dashboard → Database → Extensions → vector)
- [ ] Supabase access token confirmed → SUPABASE_ACCESS_TOKEN (for MCP)

### n8n
- [ ] n8n accessible at https://aiautomata.co.za
- [ ] API key generated → N8N_API_KEY
- [ ] API tested: GET https://aiautomata.co.za/api/v1/workflows returns 200

### API Keys
- [ ] Anthropic API key created and funded → ANTHROPIC_API_KEY
- [ ] OpenAI API key created with minimum $5 credit → OPENAI_API_KEY
- [ ] GitHub personal access token → GITHUB_PERSONAL_ACCESS_TOKEN

### Target Mailboxes
- [ ] Mailbox 1 email address confirmed: ___________________
- [ ] Mailbox 2 email address confirmed: ___________________
- [ ] ElevateX staff email list collected for Supabase Auth invites

### Project Setup
- [ ] Next.js 15 project created
- [ ] Dependencies installed (anthropic, openai, supabase, supabase-ssr)
- [ ] .env.local created with all variables
- [ ] Git repository initialised
- [ ] Initial commit made

---

## Session Notes

### 2026-06-22 — Project initialised
- Claude Code project files created (CLAUDE.md, settings.json, agents, skills, rules, workflow)
- Confirmed: all emails in Microsoft 365 — no PST parser needed (see DECISIONS.md D003)
- Pre-build checklist ready — complete all items before writing application code
- Next session: complete pre-build checklist then start Task 0.1

---

## How to Update This File

At end of every session:
1. Check off completed tasks
2. Update Current Phase and Current Task
3. Update Current Branch
4. Move completed tasks to checked state
5. Update any blockers in KNOWN_ISSUES.md
6. Write a brief session note
7. Commit: `git add BUILD_STATUS.md && git commit -m "chore: update build status"`
