export type Department = 'HR' | 'Sales' | 'Ops' | 'Finance'

export type Email = {
  id: string
  message_id: string
  source: 'graph'
  mailbox: string
  subject: string | null
  sender_email: string | null
  sender_name: string | null
  recipients: Record<string, unknown>[] | null
  body_text: string | null
  body_preview: string | null
  department: Department | null
  received_at: string | null
  thread_id: string | null
  has_attachments: boolean
  embedding: number[] | null
  created_at: string
}

export type SearchResult = {
  id: string
  message_id: string
  mailbox: string
  subject: string | null
  sender_email: string | null
  sender_name: string | null
  body_preview: string | null
  department: Department | null
  received_at: string | null
  thread_id: string | null
  has_attachments: boolean
  score: number
}
