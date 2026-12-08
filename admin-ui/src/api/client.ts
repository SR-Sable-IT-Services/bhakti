import type {
  ActivityEvent,
  Content,
  DinviseshItem,
  DinviseshStatus,
  DraftResult,
  Entry,
  ImportResult,
  ImportSummary,
  Period,
  StatusResponse,
  VoiceResult,
} from './types'

export class ApiError extends Error {
  readonly status: number
  constructor(status: number, message: string) {
    super(message)
    this.status = status
  }
}

export const TOKEN_KEY = 'bhakti-admin-token'
export const UNAUTHORIZED_EVENT = 'bhakti-unauthorized'

const getToken = () => sessionStorage.getItem(TOKEN_KEY) ?? ''

function friendly(status: number, message?: string): string {
  if (status === 401) return 'This token was not accepted. Check it and try again.'
  if (status === 429) return 'Too many wrong tries from this address. Wait about 15 minutes.'
  if (status === 503) return 'The admin API is switched off on the server (no review token is set).'
  return message || `Request failed (${status})`
}

async function call<T>(path: string, method = 'GET', body?: unknown): Promise<T> {
  let res: Response
  try {
    res = await fetch('/admin/api' + path, {
      method,
      headers: { Authorization: `Bearer ${getToken()}`, 'Content-Type': 'application/json' },
      body: body === undefined ? undefined : JSON.stringify(body),
    })
  } catch {
    throw new ApiError(0, 'Cannot reach the server. Check your connection.')
  }
  const data = await res.json().catch(() => ({}))
  if (!res.ok) {
    if (res.status === 401 && getToken()) window.dispatchEvent(new Event(UNAUTHORIZED_EVENT))
    throw new ApiError(res.status, friendly(res.status, (data as { error?: string }).error))
  }
  return data as T
}

export const entryPath = (e: Pick<Entry, 'period' | 'key' | 'rashi'>) =>
  `/entries/${e.period}/${e.key}/${e.rashi}`

export const api = {
  status: (days = 7) => call<StatusResponse>(`/status?days=${days}`),
  pending: () => call<{ entries: Entry[] }>('/entries/pending').then((r) => r.entries),
  entries: (period: Period, key: string) =>
    call<{ entries: Entry[] }>(`/entries?period=${period}&key=${key}`).then((r) => r.entries),
  draft: (period: Period, key: string, force = false) =>
    call<DraftResult>('/draft', 'POST', { period, key, force }),
  save: (e: Entry, content: Record<'mr' | 'en', Content>, reviewer: string) =>
    call<Entry>(entryPath(e), 'PUT', { content, reviewer }),
  dinvishesh: (status: DinviseshStatus) =>
    call<{ items: DinviseshItem[] }>(`/dinvishesh?status=${status}`).then((r) => r.items),
  decideDinvishesh: (id: string, verb: 'approve' | 'reject', reviewer: string) =>
    call<DinviseshItem>(`/dinvishesh/${encodeURIComponent(id)}/${verb}`, 'POST', { reviewer }),
  importDinvishesh: (monthDay: string, source: 'mr' | 'en' | 'both') =>
    call<{ results: ImportResult[] }>('/dinvishesh/import', 'POST', { monthDay, source }).then((r) => r.results),
  activity: (limit = 100) =>
    call<{ events: ActivityEvent[] }>(`/activity?limit=${limit}`).then((r) => r.events),
  renderVoice: (from: string, days: number, locations: string[]) =>
    call<VoiceResult>('/voice/render', 'POST', { from, days, locations }),
  exportAll: () => call<unknown>('/export'),
  importAll: (doc: unknown, overwrite: boolean) =>
    call<ImportSummary>(`/import?overwrite=${overwrite}`, 'POST', doc),
  approve: (e: Entry, reviewer: string) =>
    call<Entry>(entryPath(e) + '/approve', 'POST', { reviewer }),
  reject: (e: Entry, reason: string, reviewer: string) =>
    call<Entry>(entryPath(e) + '/reject', 'POST', { reviewer, reason }),
}
