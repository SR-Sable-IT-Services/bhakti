import { render, screen, waitFor, within } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import { beforeEach, describe, expect, it, vi } from 'vitest'
import App, { createClient } from './App'
import { TOKEN_KEY } from './api/client'
import type { DinviseshItem, Entry } from './api/types'
import { addDays, firstOfMonth, mondayOf, periodKey, stepKey } from './rashis'

const body = (h: string) => ({ headline: h, overall: 'Overall' })
const entry = (rashi: string, status: Entry['status'], key = '2026-12-09'): Entry => ({
  period: 'day',
  key,
  rashi,
  source: 'template',
  status,
  content: { mr: body(`${rashi} मराठी`), en: body(`${rashi} en`) },
})
const item = (id: string, status: DinviseshItem['status'], monthDay = '12-09'): DinviseshItem => ({
  id,
  monthDay,
  kind: 'birth',
  year: 1900,
  mr: `${id} मराठी`,
  en: `${id} english`,
  origin: 'wikipedia',
  source: 'Wikipedia',
  sourceUrl: 'https://example.org/x',
  status,
})

type Call = { url: string; method: string; body?: any }
let calls: Call[]
let entries: Entry[]
let items: DinviseshItem[]

beforeEach(() => {
  calls = []
  entries = [entry('mesha', 'approved'), entry('vrishabha', 'draft')]
  items = [item('a1', 'pending'), item('a2', 'pending', '03-04')]
  vi.stubGlobal(
    'fetch',
    vi.fn(async (url: string, init?: RequestInit) => {
      const method = init?.method ?? 'GET'
      calls.push({ url, method, body: init?.body ? JSON.parse(String(init.body)) : undefined })
      const ok = (d: unknown) => ({ ok: true, status: 200, json: async () => d })
      if (url.includes('/entries?')) return ok({ entries })
      if (url.includes('/dinvishesh?status=')) {
        const s = url.split('=')[1]
        return ok({ items: items.filter((i) => i.status === s) })
      }
      if (url.includes('/dinvishesh/import')) return ok({ results: [{ source: 'mr', added: 3, candidates: 5, found: true }] })
      if (url.includes('/dinvishesh/')) {
        const [, id, verb] = url.match(/dinvishesh\/([^/]+)\/(approve|reject)/)!
        items = items.map((i) => (i.id === id ? { ...i, status: verb === 'approve' ? 'approved' : 'rejected' } : i))
        return ok({})
      }
      if (url.includes('/draft')) return ok({ created: 10, skipped: 2, failed: [] })
      return ok({})
    }),
  )
  sessionStorage.setItem(TOKEN_KEY, 'a-valid-token-123')
})

describe('date helpers', () => {
  it('finds the Monday of a week and steps days', () => {
    expect(mondayOf('2026-12-09')).toBe('2026-12-07') // Wednesday
    expect(mondayOf('2026-12-07')).toBe('2026-12-07')
    expect(mondayOf('2026-12-13')).toBe('2026-12-07') // Sunday
    expect(addDays('2026-12-31', 1)).toBe('2027-01-01')
  })

  it('files months under their first day and steps month by month', () => {
    expect(firstOfMonth('2026-12-09')).toBe('2026-12-01')
    expect(periodKey('month', '2026-12-31')).toBe('2026-12-01')
    expect(periodKey('week', '2026-12-09')).toBe('2026-12-07')
    expect(periodKey('day', '2026-12-09')).toBe('2026-12-09')
    expect(stepKey('month', '2026-12-01', 1)).toBe('2027-01-01')
    expect(stepKey('month', '2026-01-01', -1)).toBe('2025-12-01')
    expect(stepKey('month', '2026-03-01', -1)).toBe('2026-02-01')
    expect(stepKey('week', '2026-12-07', 1)).toBe('2026-12-14')
  })
})

describe('browse', () => {
  beforeEach(() => {
    window.location.hash = '#/browse?date=2026-12-09'
  })

  it('shows every rashi with its status, and "none yet" for missing ones', async () => {
    render(<App client={createClient()} />)
    const grid = await screen.findByRole('list', { name: 'Rashis' })
    expect(within(grid).getByRole('button', { name: /mesha approved/ })).toBeEnabled()
    expect(within(grid).getByRole('button', { name: /vrishabha draft/ })).toBeEnabled()
    expect(within(grid).getByRole('button', { name: /tula none yet/ })).toBeDisabled()
    expect(screen.getByText(/10 rashis have no entry/)).toBeInTheDocument()
  })

  it('warns that a live entry goes off the app when edited, and saves it back as draft', async () => {
    render(<App client={createClient()} />)
    await userEvent.click(await screen.findByRole('button', { name: /mesha approved/ }))
    expect(await screen.findByText(/live in the app/i)).toBeInTheDocument()
    expect(screen.getByRole('button', { name: /^live/i })).toBeDisabled()
    const field = screen.getByDisplayValue('mesha en')
    await userEvent.clear(field)
    await userEvent.type(field, 'Fixed')
    await userEvent.click(screen.getByRole('button', { name: /save as draft/i }))
    await waitFor(() => expect(calls.some((c) => c.method === 'PUT' && c.url.endsWith('/day/2026-12-09/mesha'))).toBe(true))
    expect(calls.find((c) => c.method === 'PUT')?.body.content.en.headline).toBe('Fixed')
  })

  it('can take a live entry down', async () => {
    render(<App client={createClient()} />)
    await userEvent.click(await screen.findByRole('button', { name: /mesha approved/ }))
    await userEvent.type(await screen.findByLabelText(/reason for rejecting/i), 'Wrong tithi')
    await userEvent.click(screen.getByRole('button', { name: /take down/i }))
    await waitFor(() => expect(calls.find((c) => c.url.endsWith('/mesha/reject'))?.body.reason).toBe('Wrong tithi'))
  })

  it('moves to the next day and a week snaps to Monday', async () => {
    render(<App client={createClient()} />)
    await screen.findByRole('list', { name: 'Rashis' })
    await userEvent.click(screen.getByRole('button', { name: 'Next' }))
    await waitFor(() => expect(calls.some((c) => c.url.includes('period=day&key=2026-12-10'))).toBe(true))
    await userEvent.selectOptions(screen.getByLabelText('Period'), 'week')
    await waitFor(() => expect(calls.some((c) => c.url.includes('period=week&key=2026-12-07'))).toBe(true))
  })

  it('drafts the missing rashis', async () => {
    render(<App client={createClient()} />)
    await userEvent.click(await screen.findByRole('button', { name: /draft missing/i }))
    await waitFor(() => expect(calls.find((c) => c.url.endsWith('/draft'))?.body).toMatchObject({ period: 'day', key: '2026-12-09' }))
    expect(await screen.findByText(/10 new drafts/)).toBeInTheDocument()
  })
})

describe('dinvishesh', () => {
  beforeEach(() => {
    window.location.hash = '#/dinvishesh'
  })

  it('lists pending items with both languages and a source link', async () => {
    render(<App client={createClient()} />)
    expect(await screen.findByText('a1 मराठी')).toBeInTheDocument()
    expect(screen.getByText('a1 english')).toBeInTheDocument()
    expect(screen.getAllByRole('link', { name: 'source' })[0]).toHaveAttribute('href', 'https://example.org/x')
  })

  it('approves one item and it leaves the pending list', async () => {
    render(<App client={createClient()} />)
    const card = (await screen.findByText('a1 मराठी')).closest('li')!
    await userEvent.click(within(card).getByRole('button', { name: 'Approve' }))
    await waitFor(() => expect(calls.some((c) => c.method === 'POST' && c.url.includes('/dinvishesh/a1/approve'))).toBe(true))
    await waitFor(() => expect(screen.queryByText('a1 मराठी')).not.toBeInTheDocument())
    expect(screen.getByText('a2 मराठी')).toBeInTheDocument()
  })

  it('filters by month, and approve-all only touches what is shown', async () => {
    vi.spyOn(window, 'confirm').mockReturnValue(true)
    render(<App client={createClient()} />)
    await screen.findByText('a1 मराठी')
    await userEvent.selectOptions(screen.getByLabelText('Month'), '12')
    expect(screen.queryByText('a2 मराठी')).not.toBeInTheDocument()
    await userEvent.click(screen.getByRole('button', { name: /approve all \(1\)/i }))
    await waitFor(() => expect(calls.filter((c) => c.url.includes('/approve'))).toHaveLength(1))
    expect(calls.some((c) => c.url.includes('/a2/'))).toBe(false)
  })

  it('imports from Wikipedia and reports the result', async () => {
    render(<App client={createClient()} />)
    await userEvent.click(await screen.findByText(/fetch candidates/i))
    await userEvent.type(screen.getByLabelText('Day (MM-DD)'), '12-09')
    await userEvent.click(screen.getByRole('button', { name: 'Fetch' }))
    await waitFor(() => expect(calls.find((c) => c.url.endsWith('/dinvishesh/import'))?.body).toEqual({ monthDay: '12-09', source: 'both' }))
    expect(await screen.findByText(/mr: 3 new of 5/)).toBeInTheDocument()
  })
})
