# Known Issues and Blockers — ElevateX Email Archive

> Add issues here as they are discovered during the build.
> Claude reads this at the start of every session.
> Move to Resolved when fixed.

## Active Issues

| ID | Issue | Severity | File/Location | Reported | Status |
|---|---|---|---|---|---|
| — | No issues yet — project not started | — | — | — | — |

Severity: 🔴 Critical | 🟡 High | 🟢 Medium | ⚪ Low

## Resolved Issues

| ID | Issue | Fix Applied | Resolved Date |
|---|---|---|---|
| — | — | — | — |

---

## How to Add an Issue

When you find a bug or blocker:
1. Add it to Active Issues with ID (I001, I002...), description, severity, file location
2. Commit: `git add KNOWN_ISSUES.md && git commit -m "chore: log known issue [ID]"`
3. When fixed: move to Resolved with fix description and date

## Pre-Build Risks to Watch

These are not yet issues but are known risks that may become issues during the build:

| Risk | Watch For | Mitigation |
|---|---|---|
| Azure AD admin consent delayed | Graph API returning 403 | Request consent URL on Day 1 — track as blocker if not resolved by Day 2 |
| Graph API rate limit during ingestion | HTTP 429 responses in n8n logs | Retry-After handling in n8n workflow |
| n8n unreachable at aiautomata.co.za | Connection refused or auth error | Test on Day 1 before any work starts |
| Exchange Online archive not licensed | Graph API returns 404 on archive folders | Verify In-Place Archive is enabled per mailbox in M365 admin |
