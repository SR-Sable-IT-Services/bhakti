import { useQuery } from '@tanstack/react-query'
import { Link } from 'react-router-dom'
import { api } from '../api/client'
import type { ActivityEvent } from '../api/types'

const VERB: Record<string, string> = {
  approve: 'approved',
  reject: 'rejected',
  edit: 'edited',
  generate: 'drafted',
}

function target(e: ActivityEvent) {
  if (e.type === 'dinvishesh') return <Link to="/dinvishesh">Dinvishesh {e.monthDay}</Link>
  const date = e.period === 'week' ? `week of ${e.key}` : e.period === 'month' ? `month of ${e.key}` : e.key
  return (
    <Link to={`/browse?period=${e.period}&date=${e.key}&rashi=${e.rashi}`}>
      {e.rashi} · {date}
    </Link>
  )
}

/** Who did what, newest first. */
export function History() {
  const events = useQuery({ queryKey: ['activity'], queryFn: () => api.activity(100), refetchOnMount: 'always' })
  if (events.isPending) return <p>Loading…</p>
  if (events.isError) return <p role="alert" className="err">{events.error.message}</p>
  if (events.data.length === 0) return <p className="empty">No review activity yet.</p>
  return (
    <table className="history-table">
      <caption className="muted">The latest 100 events (drafting, edits, approvals, rejections).</caption>
      <thead>
        <tr>
          <th scope="col">When</th>
          <th scope="col">Who</th>
          <th scope="col">What</th>
          <th scope="col">Entry</th>
        </tr>
      </thead>
      <tbody>
        {events.data.map((e, i) => (
          <tr key={i} className={e.action}>
            <td>
              <time dateTime={e.at}>{new Date(e.at).toLocaleString()}</time>
            </td>
            <td>{e.by}</td>
            <td>
              {VERB[e.action] ?? e.action}
              {e.reason ? <span className="muted"> · “{e.reason}”</span> : null}
            </td>
            <td>{target(e)}</td>
          </tr>
        ))}
      </tbody>
    </table>
  )
}
