import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query'
import { useState } from 'react'
import { api } from '../api/client'
import type { DinviseshItem, DinviseshStatus } from '../api/types'
import { useAuth } from '../auth'

const STATUSES: DinviseshStatus[] = ['pending', 'approved', 'rejected']

export function Dinvishesh() {
  const { reviewer } = useAuth()
  const qc = useQueryClient()
  const [status, setStatus] = useState<DinviseshStatus>('pending')
  const [month, setMonth] = useState('')
  const [message, setMessage] = useState('')
  const [monthDay, setMonthDay] = useState('')
  const [source, setSource] = useState<'mr' | 'en' | 'both'>('both')

  const items = useQuery({ queryKey: ['dinvishesh', status], queryFn: () => api.dinvishesh(status) })
  const shown = (items.data ?? []).filter((i) => !month || i.monthDay.startsWith(month + '-'))
  const refresh = () =>
    Promise.all([
      qc.invalidateQueries({ queryKey: ['dinvishesh'] }),
      qc.invalidateQueries({ queryKey: ['status'] }),
    ])

  const decide = useMutation({
    mutationFn: async (a: { item: DinviseshItem; verb: 'approve' | 'reject' }) => {
      await api.decideDinvishesh(a.item.id, a.verb, reviewer)
      return a
    },
    onSuccess: async (a) => {
      setMessage(`${a.verb === 'approve' ? 'Approved' : 'Rejected'} ${a.item.monthDay}`)
      await refresh()
    },
    onError: (e) => setMessage(e.message),
  })

  async function approveAll() {
    if (!window.confirm(`Approve ${shown.length} items? They go live in the app immediately.`)) return
    let done = 0
    try {
      for (const item of shown) {
        await api.decideDinvishesh(item.id, 'approve', reviewer)
        done++
      }
      setMessage(`Approved ${done} items`)
    } catch (e) {
      setMessage(`Approved ${done}, then stopped: ${(e as Error).message}`)
    }
    await refresh()
  }

  const importer = useMutation({
    mutationFn: () => api.importDinvishesh(monthDay.trim(), source),
    onSuccess: async (results) => {
      setMessage(
        results.map((r) => `${r.source}: ${r.added} new of ${r.candidates}${r.found ? '' : ' (page not found)'}`).join('; '),
      )
      setStatus('pending')
      await refresh()
    },
    onError: (e) => setMessage(e.message),
  })

  return (
    <div className="dinvishesh">
      <div className="row">
        <div role="tablist" aria-label="Status" className="tabs">
          {STATUSES.map((s) => (
            <button key={s} role="tab" aria-selected={s === status} onClick={() => setStatus(s)}>
              {s}
            </button>
          ))}
        </div>
        <label>
          Month{' '}
          <select value={month} onChange={(e) => setMonth(e.target.value)}>
            <option value="">All</option>
            {Array.from({ length: 12 }, (_, i) => String(i + 1).padStart(2, '0')).map((m) => (
              <option key={m}>{m}</option>
            ))}
          </select>
        </label>
        {status === 'pending' && shown.length > 0 && (
          <button className="small" onClick={() => void approveAll()}>
            Approve all ({shown.length})
          </button>
        )}
      </div>

      <details>
        <summary>Fetch candidates from Wikipedia</summary>
        <form
          className="row"
          onSubmit={(e) => {
            e.preventDefault()
            importer.mutate()
          }}
        >
          <input
            aria-label="Day (MM-DD)"
            placeholder="MM-DD"
            pattern="\d\d-\d\d"
            required
            value={monthDay}
            onChange={(e) => setMonthDay(e.target.value)}
          />
          <select aria-label="Source" value={source} onChange={(e) => setSource(e.target.value as 'mr' | 'en' | 'both')}>
            <option value="both">Marathi and English</option>
            <option value="mr">Marathi</option>
            <option value="en">English</option>
          </select>
          <button disabled={importer.isPending}>{importer.isPending ? 'Fetching…' : 'Fetch'}</button>
        </form>
      </details>

      {message && (
        <p role="status" className={decide.isError || importer.isError ? 'err' : 'ok'}>
          {message}
        </p>
      )}
      {items.isPending && <p>Loading…</p>}
      {items.isError && <p role="alert" className="err">{items.error.message}</p>}
      {items.isSuccess && shown.length === 0 && <p className="empty">No {status} items{month ? ` in month ${month}` : ''}.</p>}

      <ul className="items">
        {shown.map((i) => (
          <li key={i.id} className={`item ${i.status}`}>
            <header>
              <b>{i.monthDay}</b>
              <span>
                {i.kind}
                {i.year ? ` · ${i.year}` : ''}
              </span>
              <span className="muted">
                {i.origin ?? ''}
                {i.source ? ` · ${i.source}` : ''}
                {i.license ? ` · ${i.license}` : ''}
                {i.reviewedBy ? ` · ${i.status} by ${i.reviewedBy}` : ''}
              </span>
              {i.sourceUrl && (
                <a href={i.sourceUrl} target="_blank" rel="noreferrer">
                  source
                </a>
              )}
            </header>
            <p lang="mr">{i.mr || <span className="muted">(no Marathi text)</span>}</p>
            <p lang="en">{i.en || <span className="muted">(no English text)</span>}</p>
            <div className="actions">
              {i.status !== 'approved' && (
                <button className="primary" disabled={decide.isPending} onClick={() => decide.mutate({ item: i, verb: 'approve' })}>
                  Approve
                </button>
              )}
              {i.status !== 'rejected' && (
                <button className="danger" disabled={decide.isPending} onClick={() => decide.mutate({ item: i, verb: 'reject' })}>
                  {i.status === 'approved' ? 'Take down' : 'Reject'}
                </button>
              )}
            </div>
          </li>
        ))}
      </ul>
    </div>
  )
}
