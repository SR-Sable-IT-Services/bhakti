import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query'
import { useState } from 'react'
import { api } from '../api/client'
import type { Period } from '../api/types'
import { periodKey } from '../rashis'

const today = () => new Date().toISOString().slice(0, 10)

export function Dashboard() {
  const qc = useQueryClient()
  const status = useQuery({ queryKey: ['status'], queryFn: () => api.status(14) })
  const [period, setPeriod] = useState<Period>('day')
  const [key, setKey] = useState(today())
  const draft = useMutation({
    mutationFn: () => api.draft(period, periodKey(period, key)),
    onSuccess: () => {
      void qc.invalidateQueries({ queryKey: ['status'] })
      void qc.invalidateQueries({ queryKey: ['pending'] })
    },
  })

  if (status.isPending) return <p>Loading…</p>
  if (status.isError) return <p role="alert" className="err">{status.error.message}</p>
  const s = status.data

  return (
    <div className="dashboard">
      <section className="cards">
        <div className="stat draft">
          <b>{s.forecasts.draft}</b>
          <span>forecasts to review</span>
        </div>
        <div className="stat approved">
          <b>{s.forecasts.approved}</b>
          <span>approved</span>
        </div>
        <div className="stat">
          <b>{s.dinvishesh.pending}</b>
          <span>Dinvishesh to review</span>
        </div>
      </section>

      <section>
        <h2>Coverage: what users will see</h2>
        <p className="muted">Days with fewer than 12 approved rashis show "no forecast yet" for the rest.</p>
        <ul className="coverage">
          {s.coverage.map((c) => {
            const full = c.approved === c.of
            return (
              <li key={c.period + c.key} className={full ? 'full' : c.approved ? 'part' : 'none'}>
                <span>
                  {c.period === 'week' ? 'Week of ' : c.period === 'month' ? 'Month of ' : ''}
                  {c.key}
                </span>
                <span className="bar" aria-hidden="true">
                  <i style={{ width: `${(c.approved / c.of) * 100}%` }} />
                </span>
                <b>
                  {c.approved}/{c.of}
                </b>
              </li>
            )
          })}
        </ul>
      </section>

      <section>
        <h2>Draft now</h2>
        <div className="row">
          <select aria-label="Period" value={period} onChange={(e) => setPeriod(e.target.value as Period)}>
            <option value="day">Day</option>
            <option value="week">Week (Monday)</option>
            <option value="month">Month (first day)</option>
          </select>
          <input aria-label="Date" type="date" value={key} onChange={(e) => setKey(e.target.value)} />
          <button onClick={() => draft.mutate()} disabled={draft.isPending}>
            {draft.isPending ? 'Drafting…' : 'Draft all 12 rashis'}
          </button>
        </div>
        {draft.isError && <p role="alert" className="err">{draft.error.message}</p>}
        {draft.isSuccess && (
          <p role="status">
            {draft.data.created} new, {draft.data.skipped} already there
            {draft.data.failed.length > 0 && `, ${draft.data.failed.length} failed: ${draft.data.failed.join(' | ')}`}
          </p>
        )}
      </section>

      <section>
        <h2>Source and background jobs</h2>
        <p className="muted">
          Drafts by: {s.provider}. Server voice: {s.voiceEnabled ? 'on' : 'off'}.
        </p>
        <ul className="jobs">
          {Object.entries(s.jobs).length === 0 && <li className="muted">No job has run since the last restart.</li>}
          {Object.entries(s.jobs).map(([name, j]) => (
            <li key={name} className={j.ok ? '' : 'err'}>
              {name}: {j.at} · {j.summary}
            </li>
          ))}
        </ul>
      </section>
    </div>
  )
}
