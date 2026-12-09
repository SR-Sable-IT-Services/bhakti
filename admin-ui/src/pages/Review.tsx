import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query'
import { useCallback, useEffect, useMemo, useState } from 'react'
import { Link, useNavigate, useParams } from 'react-router-dom'
import { api } from '../api/client'
import type { Entry } from '../api/types'
import { useAuth } from '../auth'
import { zodiacIndex } from '../rashis'
import { EntryEditor } from './EntryEditor'

const idOf = (e: Pick<Entry, 'period' | 'key' | 'rashi'>) => `${e.period}/${e.key}/${e.rashi}`

export function Review() {
  const { reviewer } = useAuth()
  const qc = useQueryClient()
  const navigate = useNavigate()
  const params = useParams()
  const selectedId = params.period ? `${params.period}/${params.key}/${params.rashi}` : undefined
  const [rashiFilter, setRashiFilter] = useState('')
  const [message, setMessage] = useState('')

  const pending = useQuery({ queryKey: ['pending'], queryFn: api.pending })
  const all = useMemo(
    () => [...(pending.data ?? [])].sort((a, b) => a.key.localeCompare(b.key) || zodiacIndex(a.rashi) - zodiacIndex(b.rashi)),
    [pending.data],
  )
  const rashis = useMemo(() => [...new Set(all.map((e) => e.rashi))].sort(), [all])
  const list = useMemo(() => all.filter((e) => !rashiFilter || e.rashi === rashiFilter), [all, rashiFilter])
  const selected = list.find((e) => idOf(e) === selectedId)

  const open = useCallback((e?: Entry) => void navigate(e ? `/review/${idOf(e)}` : '/review'), [navigate])
  const refresh = () => qc.invalidateQueries({ queryKey: ['pending'] }).then(() => qc.invalidateQueries({ queryKey: ['status'] }))

  /** The entry to show once `done` has left the list. */
  function after(done: Entry): Entry | undefined {
    const i = list.findIndex((e) => idOf(e) === idOf(done))
    return list[i + 1] ?? list[i - 1]
  }

  const act = useMutation({
    mutationFn: async (a: { entry: Entry; run: () => Promise<unknown>; done: string }) => {
      await a.run()
      return a
    },
    onSuccess: async (a) => {
      setMessage(a.done)
      const next = after(a.entry)
      await refresh()
      open(next)
    },
    onError: (e) => setMessage(e.message),
  })

  const approve = (entry: Entry, content?: Entry['content'], dirty = false) =>
    act.mutate({
      entry,
      done: `Approved ${entry.rashi} ${entry.key}`,
      run: async () => {
        if (dirty && content) await api.save(entry, content, reviewer)
        await api.approve(entry, reviewer)
      },
    })

  const reject = (entry: Entry, reason: string) =>
    act.mutate({ entry, done: `Rejected ${entry.rashi} ${entry.key}`, run: () => api.reject(entry, reason, reviewer) })

  async function approveDate(key: string) {
    const ok = list.filter((e) => e.key === key && !(e.errors?.length))
    if (ok.length === 0) return
    if (!window.confirm(`Approve ${ok.length} entries for ${key}? They go live in the app immediately.`)) return
    let done = 0
    try {
      for (const e of ok) {
        await api.approve(e, reviewer)
        done++
      }
      setMessage(`Approved ${done} entries for ${key}`)
    } catch (e) {
      setMessage(`Approved ${done}, then stopped: ${(e as Error).message}`)
    }
    await refresh()
    open(undefined)
  }

  // Keyboard: J/K move, A approve, R go to the reject reason.
  useEffect(() => {
    function onKey(ev: KeyboardEvent) {
      const t = ev.target as HTMLElement
      if (['INPUT', 'TEXTAREA', 'SELECT'].includes(t.tagName) || ev.metaKey || ev.ctrlKey || ev.altKey) return
      const i = list.findIndex((e) => idOf(e) === selectedId)
      if (ev.key === 'j') open(list[Math.min(i + 1, list.length - 1)])
      else if (ev.key === 'k') open(list[Math.max(i - 1, 0)])
      else if (ev.key === 'a' && selected && !(selected.errors?.length)) approve(selected)
      else if (ev.key === 'r' && selected) document.getElementById('reject-reason')?.focus()
    }
    window.addEventListener('keydown', onKey)
    return () => window.removeEventListener('keydown', onKey)
  })

  if (pending.isPending) return <p>Loading…</p>
  if (pending.isError) return <p role="alert" className="err">{pending.error.message}</p>

  const byDate = new Map<string, Entry[]>()
  for (const e of list) byDate.set(`${e.period}:${e.key}`, [...(byDate.get(`${e.period}:${e.key}`) ?? []), e])

  return (
    <div className={`review ${selected ? 'has-detail' : ''}`}>
      <aside className="queue" aria-label="Drafts to review">
        <div className="row">
          <label>
            Rashi{' '}
            <select value={rashiFilter} onChange={(e) => setRashiFilter(e.target.value)}>
              <option value="">All</option>
              {rashis.map((r) => (
                <option key={r}>{r}</option>
              ))}
            </select>
          </label>
          <span className="muted">{list.length} to review</span>
        </div>
        {list.length === 0 && (
          <p className="empty">
            Nothing waiting for review. Draft more days from the <Link to="/">dashboard</Link>.
          </p>
        )}
        {[...byDate.entries()].map(([group, entries]) => (
          <section key={group}>
            <h2>
              {entries[0].period === 'week' ? 'Week of ' : entries[0].period === 'month' ? 'Month of ' : ''}
              {entries[0].key}
              <button className="small" onClick={() => void approveDate(entries[0].key)}>
                Approve all ({entries.filter((e) => !e.errors?.length).length})
              </button>
            </h2>
            <ul>
              {entries.map((e) => (
                <li key={idOf(e)}>
                  <Link
                    to={`/review/${idOf(e)}`}
                    aria-current={idOf(e) === selectedId ? 'true' : undefined}
                    className={e.errors?.length ? 'bad' : ''}
                  >
                    {e.rashi}
                    <span className="muted">{e.errors?.length ? ' · has errors' : e.warnings?.length ? ' · check' : ''}</span>
                  </Link>
                </li>
              ))}
            </ul>
          </section>
        ))}
      </aside>

      <section className="detail">
        {message && (
          <p role="status" className={act.isError ? 'err' : 'ok'}>
            {message}
          </p>
        )}
        {selected ? (
          <>
            <Link className="back" to="/review">
              ← Back to list
            </Link>
            <EntryEditor
              key={idOf(selected) + JSON.stringify(selected.content)}
              entry={selected}
              busy={act.isPending}
              onApprove={(content, dirty) => approve(selected, content, dirty)}
              onSave={(content) =>
                act.mutate({
                  entry: selected,
                  done: `Saved ${selected.rashi} as draft`,
                  run: () => api.save(selected, content, reviewer),
                })
              }
              onReject={(reason) => reject(selected, reason)}
            />
          </>
        ) : (
          list.length > 0 && <p className="muted pick">Pick an entry on the left. Shortcuts: J / K next / previous, A approve, R reject.</p>
        )}
      </section>
    </div>
  )
}
