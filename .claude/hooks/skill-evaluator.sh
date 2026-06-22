#!/bin/bash
# Skill Evaluator v1.0 — ElevateX Email Archive — Ai Dynamic Advisory
# Runs on every UserPromptSubmit
# Reads the prompt and suggests relevant skills before Claude starts

PROMPT=$(cat 2>/dev/null | python3 -c "
import sys, json
try:
    d = json.load(sys.stdin)
    print(d.get('prompt', ''))
except:
    pass
" 2>/dev/null)

if [ -z "$PROMPT" ]; then exit 0; fi

suggestions=()

# Email ingestion
if echo "$PROMPT" | grep -qi "ingest\|mailbox\|graph api\|microsoft\|archive\|PST\|pull emails\|sync emails"; then
  suggestions+=("/run-ingestion — triggers Graph API email pull into Supabase via n8n")
fi

# Vector search / embeddings
if echo "$PROMPT" | grep -qi "embedding\|vector\|semantic\|pgvector\|similarity\|reindex\|missing embed"; then
  suggestions+=("/reindex — regenerates embeddings for emails with null embedding")
fi

# Department classification
if echo "$PROMPT" | grep -qi "classify\|department\|tagging\|HR\|sales\|ops\|finance\|label\|reclassify"; then
  suggestions+=("/reclassify — reruns Haiku classification on emails with null department")
fi

# Audit and review
if echo "$PROMPT" | grep -qi "audit\|review all\|check everything\|health check\|analyse\|analyze"; then
  suggestions+=("/audit — 9-category parallel codebase health check")
fi

# Adversarial review
if echo "$PROMPT" | grep -qi "what's wrong\|find bugs\|review\|critique\|check my\|adversarial"; then
  suggestions+=("@code-auditor — adversarially challenges Graph API pagination, embedding batching, RLS gaps, PST idempotency")
fi

# Security
if echo "$PROMPT" | grep -qi "security\|vulnerabilit\|auth\|token\|secret\|RLS\|access control\|expose"; then
  suggestions+=("/security-check — scan for hardcoded secrets, unprotected routes, exposed API keys")
fi

# Database / Supabase
if echo "$PROMPT" | grep -qi "table\|schema\|migration\|database\|RLS\|policy\|supabase\|sql"; then
  suggestions+=("/add-supabase-table — creates migration file with RLS-ready table")
fi

# API routes
if echo "$PROMPT" | grep -qi "api\|endpoint\|route handler\|backend\|route\.ts"; then
  suggestions+=("/add-api-route — adds Next.js App Router route with auth check")
fi

# Session restore
if echo "$PROMPT" | grep -qi "where were we\|last session\|continue\|pick up\|restore\|context\|what was"; then
  suggestions+=("/restore-session — recovers full context from previous session")
fi

# Codebase structure
if echo "$PROMPT" | grep -qi "structure\|visualis\|map\|overview\|explore\|codebase\|architecture"; then
  suggestions+=("/visualise — generates interactive codebase tree in browser")
fi

# Research
if echo "$PROMPT" | grep -qi "how does\|what is the\|documentation\|how to\|best way\|graph api\|libpff"; then
  suggestions+=("@research — fetches official docs before implementing unfamiliar APIs")
fi

# DevOps / deployment
if echo "$PROMPT" | grep -qi "deploy\|n8n\|workflow\|migration\|production\|supabase push"; then
  suggestions+=("@devops-agent — manages n8n workflows, Supabase migrations, production deployment")
fi

# Output suggestions
if [ ${#suggestions[@]} -gt 0 ]; then
  echo ""
  echo "Suggested skills/agents for this task:"
  for s in "${suggestions[@]}"; do
    echo "   $s"
  done
  echo ""
fi

exit 0
