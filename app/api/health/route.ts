import { createServerClient } from '@/lib/supabase/server'
import { NextResponse } from 'next/server'

export async function GET() {
  const start = Date.now()

  try {
    const supabase = await createServerClient()
    const { error } = await supabase.from('emails').select('id').limit(1)
    const latencyMs = Date.now() - start

    if (error) {
      return NextResponse.json(
        { status: 'degraded', supabase: 'error', error: error.message, latencyMs },
        { status: 200 }
      )
    }

    return NextResponse.json({ status: 'ok', supabase: 'connected', latencyMs })
  } catch (err) {
    return NextResponse.json(
      {
        status: 'error',
        supabase: 'unreachable',
        error: err instanceof Error ? err.message : 'unknown error',
        latencyMs: Date.now() - start,
      },
      { status: 200 }
    )
  }
}
