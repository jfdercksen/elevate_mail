# Architecture and Design Decisions — ElevateX Email Archive

> Every significant decision made during the build is recorded here.
> Claude reads this at the start of every session to avoid contradicting decisions already made.

---

## Stack Decisions

### D001 — pgvector over dedicated vector database
**Decision:** Use pgvector extension on existing Supabase PostgreSQL rather than Pinecone, Weaviate, or Qdrant.
**Reason:** Supabase is already running for ElevateX. pgvector enables hybrid search (cosine similarity + FTS) in a single SQL query with no additional service, no additional cost, and no fan-out latency. The expected email volume (tens of thousands for MVP) is well within pgvector HNSW performance range.
**Date:** June 2026
**Decided by:** Ai Dynamic Advisory

### D002 — Claude Haiku for department classification
**Decision:** Use Claude Haiku 4.5 for HR / Sales / Ops / Finance email classification.
**Reason:** Four-category classification with a fixed system prompt is a simple task well-suited to Haiku's speed and low cost (~$0.25/MTok input). A rules-based classifier would require manual maintenance as email patterns change. A custom fine-tuned model is out of scope. Haiku gives accurate classification at near-zero cost.
**Date:** June 2026
**Decided by:** Ai Dynamic Advisory

### D003 — No PST parser — all emails are in Microsoft 365
**Decision:** No PST parsing pipeline is needed. All archive mailboxes are online in Exchange Online (Microsoft 365) and accessible via the Graph API.
**Reason:** Originally scoped as a dual-source system (Graph API for live mail + libpff for PST archives). Confirmed on 2026-06-22 that ElevateX has no offline PST files — all historical email lives in M365 online archive mailboxes. The entire ingestion pipeline is Graph API only.
**Consequences:** Removes scripts/parse-pst.py, n8n-workflows/pst-ingestion.json, libpff/pypff dependency, N8N_WEBHOOK_PST_URL and N8N_WEBHOOK_SECRET environment variables, and all PST-related rules.
**Date:** June 2026
**Decided by:** Developer (confirmed with ElevateX)

### D004 — App-only Graph API authentication
**Decision:** Use client credentials (app-only auth) for Microsoft Graph API access to shared mailboxes, not delegated user authentication.
**Reason:** Ingestion is an automated, unattended process run by n8n on a schedule. Delegated auth requires a signed-in user, which breaks unattended automation. App-only auth with Mail.Read application permission is the correct pattern for accessing shared mailboxes without user interaction.
**Date:** June 2026
**Decided by:** Ai Dynamic Advisory

### D005 — Hybrid search weighting: 70% semantic, 30% keyword
**Decision:** In the search_emails() SQL function, weight pgvector cosine similarity at 0.7 and Postgres FTS ts_rank at 0.3.
**Reason:** Email search benefits from semantic understanding (finding conceptually related emails even without exact keyword match) more than exact keyword matching. The 70/30 split is a well-established starting point for email-domain RAG systems. This can be tuned in Phase 2 based on user feedback. Do not change these weights without updating this decision log.
**Date:** June 2026
**Decided by:** Ai Dynamic Advisory

### D006 — OpenAI text-embedding-3-small for vector embeddings
**Decision:** Use OpenAI text-embedding-3-small (1536 dimensions) for generating email embeddings, not Voyage AI or a local embedding model.
**Reason:** text-embedding-3-small has the best track record with pgvector in production, costs $0.02/MTok (cheapest mainstream option), produces 1536-dimension vectors compatible with the HNSW index configuration, and is callable from n8n without custom tooling. Voyage AI (Anthropic's recommendation) would also work but adds an additional vendor relationship for marginal quality improvement.
**Date:** June 2026
**Decided by:** Ai Dynamic Advisory

### D007 — n8n as ingestion orchestrator
**Decision:** Use the existing n8n instance at aiautomata.co.za to orchestrate all email ingestion (Graph API polling, Haiku classification, OpenAI embedding, Supabase upsert), rather than building a custom ingestion service.
**Reason:** n8n is already running and maintained. Building a custom service would require additional infrastructure, deployment, and maintenance. n8n's visual workflow builder makes the ingestion pipeline inspectable and modifiable without code changes. The Graph API workflow can be triggered manually or on schedule from n8n.
**Date:** June 2026
**Decided by:** Ai Dynamic Advisory

### D008 — No staging environment
**Decision:** Deploy directly from local development to production. No separate staging VPS or staging branch.
**Reason:** This is an internal tool with a small, known user base (ElevateX staff). The risk profile of a failed deploy is low — staff can fall back to existing methods temporarily. The cost and complexity of maintaining a staging environment is not justified for this project size. Local testing + /security-check + @code-auditor review before deploying is sufficient risk mitigation.
**Date:** June 2026
**Decided by:** Developer (client accepted)

### D009 — Desktop-first UI
**Decision:** Build the UI for desktop browsers (minimum 1024px width). No mobile optimisation in MVP.
**Reason:** ElevateX staff use the archive system at their desks. Email archive search is not a mobile use case for this organisation. Mobile-first design would add significant frontend complexity for zero practical benefit in the MVP.
**Date:** June 2026
**Decided by:** Developer (client accepted)

### D010 — Supabase Auth with email/password (no Microsoft SSO)
**Decision:** Use Supabase Auth with email/password for staff login, not Microsoft SSO / Azure AD authentication.
**Reason:** Microsoft SSO integration adds OAuth complexity and requires additional Azure AD configuration (separate from the Graph API app). For an internal tool with a small, fixed user list, Supabase Auth email/password is simpler to set up and maintain. Microsoft SSO is a Phase 2 enhancement.
**Date:** June 2026
**Decided by:** Developer (client accepted)

### D011 — Department access control deferred to post-MVP
**Decision:** All authenticated ElevateX staff can search all emails in the MVP. Department-level Row Level Security (where HR staff only see HR emails) is deferred to post-MVP.
**Reason:** Implementing RLS correctly for department isolation adds significant complexity to the auth model, user management, and testing scope. The MVP goal is to prove the search pipeline works. Access control policy (who should see what) should be decided by ElevateX management before being implemented in code.
**Date:** June 2026
**Decided by:** Developer (client accepted)

### D012 — Email attachments deferred to Phase 2
**Decision:** The MVP indexes email body text only. Attachment content (PDFs, Office documents) is not extracted, stored, or searchable in Phase 2.
**Reason:** Attachment processing adds significant pipeline complexity: file type detection, PDF text extraction, Office document parsing, additional storage costs, and longer embedding processing time. The primary value of the system (finding emails by content) is deliverable without attachments.
**Date:** June 2026
**Decided by:** Developer (client accepted)
