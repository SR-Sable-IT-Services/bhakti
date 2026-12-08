export type Period = 'day' | 'week'
export type Lang = 'mr' | 'en'
export type Status = 'draft' | 'approved' | 'rejected'

/** The text fields of one forecast in one language. */
export interface Content {
  headline: string
  overall: string
  career?: string
  money?: string
  health?: string
  relations?: string
  luckyColour?: string
  caution?: string
  luckyNumber?: number
}

export interface Entry {
  period: Period
  key: string // date (day) or the week's Monday (week)
  rashi: string
  source: string
  status: Status
  content: Record<Lang, Content>
  errors?: string[]
  warnings?: string[]
  reviewedBy?: string
}

export interface Coverage {
  period: Period
  key: string
  approved: number
  of: number
}

export interface JobStatus {
  at: string
  summary: string
  ok: boolean
}

export interface StatusResponse {
  forecasts: { draft: number; approved: number; rejected: number }
  dinvishesh: { pending: number; approved: number; rejected: number }
  coverage: Coverage[]
  provider: string
  voiceEnabled: boolean
  jobs: Record<string, JobStatus>
}

export interface DraftResult {
  created: number
  skipped: number
  failed: string[]
}

export type DinviseshStatus = 'pending' | 'approved' | 'rejected'

export interface DinviseshItem {
  id: string
  monthDay: string // MM-DD
  kind: string
  year?: number | null
  mr?: string | null
  en?: string | null
  origin?: string | null
  source?: string | null
  sourceUrl?: string | null
  license?: string | null
  status: DinviseshStatus
  reviewedBy?: string | null
}

export interface ImportResult {
  source: string
  added: number
  candidates: number
  found: boolean
}
