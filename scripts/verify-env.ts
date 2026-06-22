import { readFileSync, existsSync } from 'fs'
import { resolve } from 'path'

// Load .env.local manually — tsx doesn't auto-load it like Next.js does
const envPath = resolve(process.cwd(), '.env.local')
if (existsSync(envPath)) {
  const lines = readFileSync(envPath, 'utf-8').split('\n')
  for (const line of lines) {
    const trimmed = line.trim()
    if (!trimmed || trimmed.startsWith('#')) continue
    const eqIndex = trimmed.indexOf('=')
    if (eqIndex === -1) continue
    const key = trimmed.slice(0, eqIndex).trim()
    const value = trimmed.slice(eqIndex + 1).trim()
    if (key && !(key in process.env)) {
      process.env[key] = value
    }
  }
}

const REQUIRED_VARS = [
  'NEXT_PUBLIC_SUPABASE_URL',
  'NEXT_PUBLIC_SUPABASE_ANON_KEY',
  'SUPABASE_SERVICE_ROLE_KEY',
  'ANTHROPIC_API_KEY',
  'OPENAI_API_KEY',
  'GRAPH_TENANT_ID',
  'GRAPH_CLIENT_ID',
  'GRAPH_CLIENT_SECRET',
  'N8N_BASE_URL',
  'N8N_API_KEY',
  'NEXT_PUBLIC_APP_URL',
] as const

const missing: string[] = []
const present: string[] = []

for (const varName of REQUIRED_VARS) {
  const value = process.env[varName]
  if (!value || value.trim() === '') {
    missing.push(varName)
  } else {
    present.push(varName)
  }
}

console.log('\n=== ElevateX Environment Check ===\n')

for (const varName of present) {
  console.log(`  ✓ ${varName}`)
}

if (missing.length > 0) {
  console.log()
  for (const varName of missing) {
    console.error(`  ✗ MISSING: ${varName}`)
  }
  console.log(`\n${missing.length} variable(s) missing. Add them to .env.local and re-run.\n`)
  process.exit(1)
} else {
  console.log(`\nAll ${present.length} variables present. Environment is ready.\n`)
}
