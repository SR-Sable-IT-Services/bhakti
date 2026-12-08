import { render, screen, waitFor, within } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import { beforeEach, describe, expect, it, vi } from 'vitest'
import App, { createClient } from './App'
import { TOKEN_KEY } from './api/client'
import type { Entry } from './api/types'

const content = (h: string) => ({ headline: h, overall: 'Overall text', luckyNumber: 7 })
const entry = (rashi: string, key = '2026-12-09', extra: Partial<Entry> = {}): Entry => ({
  period: 'day',
  key,
  rashi,
  source: 'anthropic',
  status: 'draft',
  content: { mr: content(`${rashi} मराठी`), en: content(`${rashi} headline`) },
  ...extra,
})

type Call = { url: string; method: string; body?: unknown }
let calls: Call[]
let pending: Entry[]
let failStatus: number | undefined

beforeEach(() => {
  calls = []
  failStatus = undefined
  pending = [entry('mesha'), entry('vrishabha'), entry('mithuna', '2026-12-10')]
  vi.stubGlobal(
    'fetch',
    vi.fn(async (url: string, init?: RequestInit) => {
      const method = init?.method ?? 'GET'
      const body = init?.body ? JSON.parse(String(init.body)) : undefined
      calls.push({ url, method, body })
      const ok = (data: unknown) => ({ ok: true, status: 200, json: async () => data })
      if (failStatus) return { ok: false, status: failStatus, json: async () => ({}) }
      if (url.endsWith('/entries/pending')) return ok({ entries: pending })
      if (url.includes('/approve')) {
        const rashi = url.split('/').at(-2)
        pending = pending.filter((e) => e.rashi !== rashi)
        return ok({})
      }
      if (method === 'PUT') return ok({})
      if (url.includes('/status')) {
        return ok({
          forecasts: { draft: 3, approved: 9, rejected: 0 },
          dinvishesh: { pending: 1, approved: 19, rejected: 0 },
          coverage: [{ period: 'day', key: '2026-12-09', approved: 5, of: 12 }],
          provider: 'anthropic',
          voiceEnabled: false,
          jobs: {},
        })
      }
      return ok({})
    }),
  )
  window.location.hash = '#/'
})

const signedIn = () => sessionStorage.setItem(TOKEN_KEY, 'a-valid-token-123')
const renderApp = () => render(<App client={createClient()} />)

describe('sign in', () => {
  it('keeps the token only when the server accepts it', async () => {
    failStatus = 401
    renderApp()
    await userEvent.type(screen.getByLabelText(/review token/i), 'a-wrong-token-123')
    await userEvent.click(screen.getByRole('button', { name: /sign in/i }))
    expect(await screen.findByRole('alert')).toHaveTextContent(/not accepted/i)
    expect(sessionStorage.getItem(TOKEN_KEY)).toBeNull()

    failStatus = undefined
    await userEvent.clear(screen.getByLabelText(/review token/i))
    await userEvent.type(screen.getByLabelText(/review token/i), 'a-valid-token-123')
    await userEvent.click(screen.getByRole('button', { name: /sign in/i }))
    expect(await screen.findByText(/forecasts to review/i)).toBeInTheDocument()
    expect(calls.at(-1)?.url).toContain('/admin/api/')
  })

  it('says so when the admin API is switched off', async () => {
    failStatus = 503
    renderApp()
    await userEvent.type(screen.getByLabelText(/review token/i), 'a-valid-token-123')
    await userEvent.click(screen.getByRole('button', { name: /sign in/i }))
    expect(await screen.findByRole('alert')).toHaveTextContent(/switched off/i)
  })
})

describe('dashboard', () => {
  it('shows counts and coverage', async () => {
    signedIn()
    renderApp()
    expect(await screen.findByText('5/12')).toBeInTheDocument()
    expect(screen.getByText('forecasts to review').previousSibling).toHaveTextContent('3')
  })
})

describe('review', () => {
  beforeEach(() => {
    signedIn()
    window.location.hash = '#/review'
  })

  it('lists drafts grouped by date and opens one with both languages', async () => {
    renderApp()
    await userEvent.click(await screen.findByRole('link', { name: /mesha/ }))
    expect(await screen.findByDisplayValue('mesha headline')).toBeInTheDocument()
    expect(screen.getByDisplayValue('mesha मराठी')).toBeInTheDocument()
  })

  it('approves with the A key, then shows the next entry', async () => {
    renderApp()
    await userEvent.click(await screen.findByRole('link', { name: /mesha/ }))
    await screen.findByDisplayValue('mesha headline')
    await userEvent.keyboard('a')
    await waitFor(() =>
      expect(calls.some((c) => c.method === 'POST' && c.url.endsWith('/day/2026-12-09/mesha/approve'))).toBe(true),
    )
    expect(await screen.findByDisplayValue('vrishabha headline')).toBeInTheDocument()
    expect(screen.queryByRole('link', { name: /^mesha/ })).not.toBeInTheDocument()
  })

  it('saves edits first, then approves', async () => {
    renderApp()
    await userEvent.click(await screen.findByRole('link', { name: /mesha/ }))
    const field = await screen.findByDisplayValue('mesha headline')
    await userEvent.clear(field)
    await userEvent.type(field, 'Better headline')
    await userEvent.click(screen.getByRole('button', { name: /save and approve/i }))
    await waitFor(() => expect(calls.some((c) => c.url.endsWith('/mesha/approve'))).toBe(true))
    const put = calls.findIndex((c) => c.method === 'PUT')
    const approve = calls.findIndex((c) => c.url.endsWith('/mesha/approve'))
    expect(put).toBeGreaterThan(-1)
    expect(put).toBeLessThan(approve)
    expect(calls[put].body).toMatchObject({ content: { en: { headline: 'Better headline' } } })
  })

  it('rejects with a reason', async () => {
    renderApp()
    await userEvent.click(await screen.findByRole('link', { name: /mesha/ }))
    await screen.findByDisplayValue('mesha headline')
    await userEvent.type(screen.getByLabelText(/reason for rejecting/i), 'Too negative')
    await userEvent.click(screen.getByRole('button', { name: /reject/i }))
    await waitFor(() =>
      expect(calls.find((c) => c.url.endsWith('/mesha/reject'))?.body).toMatchObject({ reason: 'Too negative' }),
    )
  })

  it('blocks approving an entry with errors and shows why', async () => {
    pending = [entry('mesha', '2026-12-09', { errors: ['headline too long'] })]
    renderApp()
    await userEvent.click(await screen.findByRole('link', { name: /mesha/ }))
    expect(await screen.findByText(/headline too long/)).toBeInTheDocument()
    expect(screen.getByRole('button', { name: /^approve a$/i })).toBeDisabled()
  })

  it('approve-all asks first and approves only entries without errors', async () => {
    pending = [entry('mesha'), entry('vrishabha', '2026-12-09', { errors: ['bad'] }), entry('mithuna')]
    const confirm = vi.spyOn(window, 'confirm').mockReturnValue(true)
    renderApp()
    const group = (await screen.findByText('2026-12-09')).closest('section')!
    await userEvent.click(within(group).getByRole('button', { name: /approve all \(2\)/i }))
    expect(confirm).toHaveBeenCalledWith(expect.stringContaining('2 entries'))
    await waitFor(() => expect(calls.filter((c) => c.url.endsWith('/approve'))).toHaveLength(2))
    expect(calls.some((c) => c.url.includes('/vrishabha/approve'))).toBe(false)
  })

  it('does nothing when approve-all is cancelled', async () => {
    vi.spyOn(window, 'confirm').mockReturnValue(false)
    renderApp()
    const group = (await screen.findByText('2026-12-09')).closest('section')!
    await userEvent.click(within(group).getByRole('button', { name: /approve all/i }))
    expect(calls.some((c) => c.url.includes('/approve'))).toBe(false)
  })
})
