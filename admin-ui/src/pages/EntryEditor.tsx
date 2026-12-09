import { useState } from 'react'
import type { Content, Entry, Lang } from '../api/types'

export const FIELDS: { key: keyof Content; label: string; long?: boolean; number?: boolean }[] = [
  { key: 'headline', label: 'Headline' },
  { key: 'overall', label: 'Overall', long: true },
  { key: 'career', label: 'Career' },
  { key: 'money', label: 'Money' },
  { key: 'health', label: 'Health' },
  { key: 'relations', label: 'Relations' },
  { key: 'luckyColour', label: 'Lucky colour' },
  { key: 'luckyNumber', label: 'Lucky number', number: true },
  { key: 'caution', label: 'Caution' },
]

type Draft = Record<Lang, Content>

const LANG_NAME: Record<Lang, string> = { mr: 'मराठी (Marathi)', en: 'English' }

export interface EditorActions {
  busy: boolean
  onApprove: (content: Draft, dirty: boolean) => void
  onSave: (content: Draft) => void
  onReject: (reason: string) => void
}

/** Both languages side by side (stacked on a phone). Re-mount with a new `key` per entry. */
export function EntryEditor({ entry, busy, onApprove, onSave, onReject }: { entry: Entry } & EditorActions) {
  const [draft, setDraft] = useState<Draft>(() => structuredClone(entry.content))
  const [reason, setReason] = useState('')
  const dirty = JSON.stringify(draft) !== JSON.stringify(entry.content)
  const blocked = (entry.errors?.length ?? 0) > 0

  function set(lang: Lang, field: keyof Content, value: string, number?: boolean) {
    setDraft((d) => ({
      ...d,
      [lang]: { ...d[lang], [field]: number ? (value === '' ? undefined : Number(value)) : value },
    }))
  }

  return (
    <article className={`editor ${entry.status}`}>
      <header>
        <h2>
          {entry.rashi} · {entry.period === 'week' ? 'week of ' : entry.period === 'month' ? 'month of ' : ''}
          {entry.key}
        </h2>
        <p className="muted">
          {entry.status} · written by {entry.source}
          {entry.reviewedBy ? ` · last reviewed by ${entry.reviewedBy}` : ''}
        </p>
      </header>

      {entry.status === 'approved' && (
        <p className="warn" role="note">
          This one is live in the app. Saving an edit takes it off the app until you approve it again.
        </p>
      )}
      {entry.errors?.map((m) => (
        <p key={m} role="alert" className="err">
          Cannot approve: {m}
        </p>
      ))}
      {entry.warnings?.map((m) => (
        <p key={m} className="warn">
          Check: {m}
        </p>
      ))}

      <div className="langs">
        {(['mr', 'en'] as Lang[]).map((lang) => (
          <fieldset key={lang} lang={lang}>
            <legend>{LANG_NAME[lang]}</legend>
            {FIELDS.map((f) => {
              const value = draft[lang]?.[f.key] ?? ''
              const id = `${lang}-${f.key}`
              return (
                <label key={f.key} htmlFor={id}>
                  {f.label}
                  {f.long ? (
                    <textarea id={id} rows={4} value={String(value)} onChange={(e) => set(lang, f.key, e.target.value)} />
                  ) : (
                    <input
                      id={id}
                      type={f.number ? 'number' : 'text'}
                      value={String(value)}
                      onChange={(e) => set(lang, f.key, e.target.value, f.number)}
                    />
                  )}
                </label>
              )
            })}
          </fieldset>
        ))}
      </div>

      {entry.history && entry.history.length > 0 && (
        <details className="history">
          <summary>History ({entry.history.length})</summary>
          <ul>
            {[...entry.history].reverse().map((h, i) => (
              <li key={i}>
                <time dateTime={h.at}>{new Date(h.at).toLocaleString()}</time> · {h.by} · {h.action}
                {h.reason ? ` · “${h.reason}”` : ''}
              </li>
            ))}
          </ul>
        </details>
      )}

      <div className="actions">
        <button
          className="primary"
          disabled={busy || (blocked && !dirty) || (entry.status === 'approved' && !dirty)}
          onClick={() => onApprove(draft, dirty)}
        >
          {dirty ? 'Save and approve' : entry.status === 'approved' ? 'Live' : 'Approve'} <kbd>A</kbd>
        </button>
        <button disabled={busy || !dirty} onClick={() => onSave(draft)}>
          Save as draft
        </button>
        <input
          aria-label="Reason for rejecting"
          id="reject-reason"
          placeholder="Reason to reject"
          value={reason}
          onChange={(e) => setReason(e.target.value)}
        />
        <button className="danger" disabled={busy} onClick={() => onReject(reason)}>
          {entry.status === 'approved' ? 'Take down' : 'Reject'} <kbd>R</kbd>
        </button>
      </div>
    </article>
  )
}
