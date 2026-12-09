import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query'
import { useState } from 'react'
import { useSearchParams } from 'react-router-dom'
import { api } from '../api/client'
import type { Entry, Period } from '../api/types'
import { useAuth } from '../auth'
import { periodKey, RASHIS, stepKey, zodiacIndex } from '../rashis'
import { EntryEditor } from './EntryEditor'

const todayStr = () => new Date().toISOString().slice(0, 10)

/** Any day or week, all 12 rashis, whatever their status: find one and fix it. */
export function Browse() {
  const { reviewer } = useAuth()
  const qc = useQueryClient()
  const [params, setParams] = useSearchParams()
  const asked = params.get('period')
  const period: Period = asked === 'week' || asked === 'month' ? asked : 'day'
  const rawDate = params.get('date') || todayStr()
  const key = periodKey(period, rawDate)
  const rashi = params.get('rashi') ?? ''
  const [message, setMessage] = useState('')

  const go = (next: Record<string, string>) => {
    const p = new URLSearchParams(params)
    for (const [k, v] of Object.entries(next)) {
      if (v) p.set(k, v)
      else p.delete(k)
    }
    setParams(p)
    setMessage('')
  }

  const queryKey = ['entries', period, key]
  const entries = useQuery({ queryKey, queryFn: () => api.entries(period, key) })
  const list = [...(entries.data ?? [])].sort((a, b) => zodiacIndex(a.rashi) - zodiacIndex(b.rashi))
  const selected = list.find((e) => e.rashi === rashi)
  const missing = RASHIS.filter((r) => !list.some((e) => e.rashi === r))

  const refresh = () =>
    Promise.all([
      qc.invalidateQueries({ queryKey }),
      qc.invalidateQueries({ queryKey: ['pending'] }),
      qc.invalidateQueries({ queryKey: ['status'] }),
    ])

  const act = useMutation({
    mutationFn: async (a: { run: () => Promise<unknown>; done: string }) => {
      await a.run()
      return a.done
    },
    onSuccess: async (done) => {
      setMessage(done)
      await refresh()
    },
    onError: (e) => setMessage(e.message),
  })
  const draft = useMutation({
    mutationFn: () => api.draft(period, key),
    onSuccess: async (r) => {
      setMessage(`${r.created} new drafts${r.failed.length ? `, ${r.failed.length} failed: ${r.failed.join(' | ')}` : ''}`)
      await refresh()
    },
    onError: (e) => setMessage(e.message),
  })


  return (
    <div className="browse">
      <div className="row">
        <select aria-label="Period" value={period} onChange={(e) => go({ period: e.target.value, rashi: '' })}>
          <option value="day">Day</option>
          <option value="week">Week</option>
          <option value="month">Month</option>
        </select>
        <button aria-label="Previous" onClick={() => go({ date: stepKey(period, key, -1), rashi: '' })}>
          ←
        </button>
        <input aria-label="Date" type="date" value={key} onChange={(e) => e.target.value && go({ date: e.target.value, rashi: '' })} />
        <button aria-label="Next" onClick={() => go({ date: stepKey(period, key, 1), rashi: '' })}>
          →
        </button>
        {period === 'week' && <span className="muted">week starts Monday {key}</span>}
        {period === 'month' && <span className="muted">month starting {key}</span>}
      </div>

      {entries.isPending && <p>Loading…</p>}
      {entries.isError && <p role="alert" className="err">{entries.error.message}</p>}

      {entries.isSuccess && (
        <>
          <ul className="rashi-grid" aria-label="Rashis">
            {RASHIS.map((r) => {
              const e = list.find((x) => x.rashi === r)
              return (
                <li key={r}>
                  <button
                    className={`chip ${e ? e.status : 'none'}`}
                    aria-pressed={r === rashi}
                    disabled={!e}
                    onClick={() => go({ rashi: r })}
                  >
                    {r}{' '}
                    <small>{e ? e.status : 'none yet'}</small>
                  </button>
                </li>
              )
            })}
          </ul>

          {missing.length > 0 && (
            <p className="muted">
              {missing.length === 12 ? 'Nothing drafted for this ' + period + ' yet.' : `${missing.length} rashis have no entry.`}{' '}
              <button className="small" disabled={draft.isPending} onClick={() => draft.mutate()}>
                {draft.isPending ? 'Drafting…' : 'Draft missing'}
              </button>
            </p>
          )}

          {message && (
            <p role="status" className={act.isError || draft.isError ? 'err' : 'ok'}>
              {message}
            </p>
          )}

          {selected ? (
            <EntryEditor
              key={selected.rashi + selected.key + selected.status + JSON.stringify(selected.content)}
              entry={selected}
              busy={act.isPending}
              onApprove={(content, dirty) =>
                act.mutate({
                  done: `Approved ${selected.rashi}`,
                  run: async () => {
                    if (dirty) await api.save(selected, content, reviewer)
                    await api.approve(selected, reviewer)
                  },
                })
              }
              onSave={(content) =>
                act.mutate({ done: `Saved ${selected.rashi} as draft`, run: () => api.save(selected, content, reviewer) })
              }
              onReject={(reason) =>
                act.mutate({
                  done: `${selected.status === 'approved' ? 'Took down' : 'Rejected'} ${selected.rashi}`,
                  run: () => api.reject(selected, reason, reviewer),
                })
              }
            />
          ) : (
            list.length > 0 && <p className="muted">Pick a rashi above.</p>
          )}
        </>
      )}
    </div>
  )
}

export type { Entry }
