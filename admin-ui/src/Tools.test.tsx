import { render, screen, waitFor } from '@testing-library/react'
import userEvent from '@testing-library/user-event'
import { beforeEach, describe, expect, it, vi } from 'vitest'
import App, { createClient } from './App'
import { TOKEN_KEY } from './api/client'

type Call = { url: string; method: string; body?: any }
let calls: Call[]
let voiceEnabled: boolean

beforeEach(() => {
  calls = []
  voiceEnabled = true
  vi.stubGlobal(
    'fetch',
    vi.fn(async (url: string, init?: RequestInit) => {
      const method = init?.method ?? 'GET'
      calls.push({ url, method, body: init?.body ? JSON.parse(String(init.body)) : undefined })
      const ok = (d: unknown) => ({ ok: true, status: 200, json: async () => d })
      if (url.includes('/activity')) {
        return ok({
          events: [
            { type: 'forecast', at: '2026-12-08T10:00:00Z', by: 'Ravi', action: 'reject', reason: 'tone', period: 'day', key: '2026-12-09', rashi: 'mesha' },
            { type: 'dinvishesh', at: '2026-12-08T09:00:00Z', by: 'Asha', action: 'approve', id: 'x', monthDay: '12-09' },
          ],
        })
      }
      if (url.includes('/status')) {
        return ok({ forecasts: { draft: 0, approved: 0, rejected: 0 }, dinvishesh: { pending: 0, approved: 0, rejected: 0 }, coverage: [], provider: 'template', voiceEnabled, jobs: {} })
      }
      if (url.includes('/voice/render')) return ok({ rendered: 24, existing: 3, noForecast: 1, failed: 0, capped: false })
      if (url.endsWith('/export')) return ok({ version: 1, forecasts: [{}, {}], dinvishesh: [{}] })
      if (url.includes('/import')) return ok({ added: 5, replaced: 0, kept: 2, rejected: [] })
      return ok({})
    }),
  )
  sessionStorage.setItem(TOKEN_KEY, 'a-valid-token-123')
})

describe('history', () => {
  it('lists who did what, with links to the entry', async () => {
    window.location.hash = '#/history'
    render(<App client={createClient()} />)
    expect(await screen.findByText('Ravi')).toBeInTheDocument()
    expect(screen.getByText('rejected')).toBeInTheDocument()
    expect(screen.getByText(/“tone”/)).toBeInTheDocument()
    expect(screen.getByRole('link', { name: /mesha · 2026-12-09/ })).toHaveAttribute('href', expect.stringContaining('/browse?period=day&date=2026-12-09&rashi=mesha'))
    expect(screen.getByRole('link', { name: /Dinvishesh 12-09/ })).toBeInTheDocument()
  })
})

describe('tools', () => {
  beforeEach(() => {
    window.location.hash = '#/tools'
  })

  it('renders voice for the chosen days and cities and reports the result', async () => {
    render(<App client={createClient()} />)
    const cities = await screen.findByLabelText(/cities/i)
    await userEvent.clear(cities)
    await userEvent.type(cities, 'pune, mumbai')
    await userEvent.click(screen.getByRole('button', { name: /render audio/i }))
    await waitFor(() => expect(calls.find((c) => c.url.endsWith('/voice/render'))?.body).toMatchObject({ days: 7, locations: ['pune', 'mumbai'] }))
    expect(await screen.findByText(/24 rendered, 3 already there/)).toBeInTheDocument()
  })

  it('says when server voice is off', async () => {
    voiceEnabled = false
    render(<App client={createClient()} />)
    expect(await screen.findByText(/server voice is switched off/i)).toBeInTheDocument()
  })

  it('downloads a backup', async () => {
    const create = vi.fn(() => 'blob:x')
    vi.stubGlobal('URL', Object.assign(URL, { createObjectURL: create, revokeObjectURL: vi.fn() }))
    render(<App client={createClient()} />)
    await userEvent.click(await screen.findByRole('button', { name: /download backup/i }))
    expect(await screen.findByText(/Saved 2 forecasts and 1 items/)).toBeInTheDocument()
    expect(create).toHaveBeenCalled()
  })

  it('restores without overwriting by default', async () => {
    render(<App client={createClient()} />)
    const input = await screen.findByLabelText(/backup file/i)
    await userEvent.upload(input, new File([JSON.stringify({ version: 1, forecasts: [] })], 'b.json', { type: 'application/json' }))
    await userEvent.click(screen.getByRole('button', { name: 'Restore' }))
    await waitFor(() => expect(calls.some((c) => c.url.endsWith('/import?overwrite=false'))).toBe(true))
    expect(await screen.findByText(/5 added, 0 replaced, 2 kept/)).toBeInTheDocument()
  })

  it('needs OVERWRITE typed before replacing anything', async () => {
    render(<App client={createClient()} />)
    await userEvent.upload(await screen.findByLabelText(/backup file/i), new File(['{}'], 'b.json', { type: 'application/json' }))
    await userEvent.click(screen.getByLabelText(/replace entries/i))
    const restore = screen.getByRole('button', { name: 'Restore' })
    expect(restore).toBeDisabled()
    await userEvent.type(screen.getByLabelText(/type overwrite/i), 'OVERWRITE')
    expect(restore).toBeEnabled()
    await userEvent.click(restore)
    await waitFor(() => expect(calls.some((c) => c.url.endsWith('/import?overwrite=true'))).toBe(true))
  })

  it('refuses a file that is not JSON, and a missing file', async () => {
    render(<App client={createClient()} />)
    await userEvent.click(await screen.findByRole('button', { name: 'Restore' }))
    expect(await screen.findByRole('alert')).toHaveTextContent(/choose a backup file/i)
    await userEvent.upload(screen.getByLabelText(/backup file/i), new File(['not json'], 'b.txt', { type: 'application/json' }))
    await userEvent.click(screen.getByRole('button', { name: 'Restore' }))
    expect(await screen.findByText(/not valid JSON/i)).toBeInTheDocument()
    expect(calls.some((c) => c.url.includes('/import'))).toBe(false)
  })
})
