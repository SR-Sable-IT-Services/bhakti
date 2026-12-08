import { useMutation, useQuery } from '@tanstack/react-query'
import { useRef, useState } from 'react'
import type { FormEvent } from 'react'
import { api } from '../api/client'

const today = () => new Date().toISOString().slice(0, 10)

function download(name: string, data: unknown) {
  const url = URL.createObjectURL(new Blob([JSON.stringify(data, null, 1)], { type: 'application/json' }))
  const a = document.createElement('a')
  a.href = url
  a.download = name
  a.click()
  URL.revokeObjectURL(url)
}

export function Tools() {
  const status = useQuery({ queryKey: ['status'], queryFn: () => api.status(1) })

  // ---- voice
  const [from, setFrom] = useState(today())
  const [days, setDays] = useState(7)
  const [locations, setLocations] = useState('pune')
  const voice = useMutation({
    mutationFn: () =>
      api.renderVoice(
        from,
        days,
        locations
          .split(',')
          .map((l) => l.trim())
          .filter(Boolean),
      ),
  })

  // ---- export
  const exporter = useMutation({
    mutationFn: async () => {
      const doc = (await api.exportAll()) as { forecasts: unknown[]; dinvishesh: unknown[] }
      download(`bhakti-review-${today()}.json`, doc)
      return doc
    },
  })

  // ---- import
  const file = useRef<HTMLInputElement>(null)
  const [overwrite, setOverwrite] = useState(false)
  const [confirmText, setConfirmText] = useState('')
  const [fileError, setFileError] = useState('')
  const importer = useMutation({
    mutationFn: async () => {
      const f = file.current?.files?.[0]
      if (!f) throw new Error('Choose a backup file first.')
      let doc: unknown
      try {
        doc = JSON.parse(await f.text())
      } catch {
        throw new Error('That file is not valid JSON.')
      }
      return api.importAll(doc, overwrite)
    },
  })
  const canImport = !overwrite || confirmText === 'OVERWRITE'

  function submitImport(e: FormEvent) {
    e.preventDefault()
    setFileError('')
    if (!file.current?.files?.length) return setFileError('Choose a backup file first.')
    importer.mutate()
  }

  return (
    <div className="tools">
      <section>
        <h2>Server voice</h2>
        {status.isSuccess && !status.data.voiceEnabled && (
          <p className="warn" role="note">
            Server voice is switched off on this server, so rendering will be refused. The app still reads aloud with
            the phone's own voice.
          </p>
        )}
        <form
          className="row"
          onSubmit={(e) => {
            e.preventDefault()
            voice.mutate()
          }}
        >
          <label>
            From <input type="date" value={from} onChange={(e) => setFrom(e.target.value)} required />
          </label>
          <label>
            Days{' '}
            <input type="number" min={1} max={14} value={days} onChange={(e) => setDays(Number(e.target.value))} />
          </label>
          <label>
            Cities <input value={locations} onChange={(e) => setLocations(e.target.value)} placeholder="pune, mumbai" />
          </label>
          <button disabled={voice.isPending}>{voice.isPending ? 'Rendering…' : 'Render audio for approved days'}</button>
        </form>
        {voice.isError && <p role="alert" className="err">{voice.error.message}</p>}
        {voice.isSuccess && (
          <p role="status">
            {voice.data.rendered} rendered, {voice.data.existing} already there, {voice.data.noForecast} days without
            an approved forecast, {voice.data.failed} failed{voice.data.capped ? ' (stopped at the limit; run again)' : ''}.
          </p>
        )}
      </section>

      <section>
        <h2>Back up</h2>
        <p className="muted">All forecasts, Dinvishesh items, statuses and history as one JSON file.</p>
        <button onClick={() => exporter.mutate()} disabled={exporter.isPending}>
          Download backup
        </button>
        {exporter.isError && <p role="alert" className="err">{exporter.error.message}</p>}
        {exporter.isSuccess && (
          <p role="status">
            Saved {exporter.data.forecasts.length} forecasts and {exporter.data.dinvishesh.length} items.
          </p>
        )}
      </section>

      <section>
        <h2>Restore from a backup</h2>
        <form onSubmit={submitImport}>
          <div className="row">
            <label>
              Backup file <input ref={file} type="file" accept="application/json,.json" />
            </label>
          </div>
          <div className="row">
            <label className="check">
              <input type="checkbox" checked={overwrite} onChange={(e) => setOverwrite(e.target.checked)} /> Replace entries that
              already exist
            </label>
          </div>
          {overwrite && (
            <div className="row">
              <label>
                Type OVERWRITE to confirm{' '}
                <input value={confirmText} onChange={(e) => setConfirmText(e.target.value)} autoComplete="off" />
              </label>
            </div>
          )}
          <p className="muted">Without the box ticked, existing entries are kept and only missing ones are added.</p>
          <button className={overwrite ? 'danger' : ''} disabled={importer.isPending || !canImport}>
            {importer.isPending ? 'Restoring…' : 'Restore'}
          </button>
        </form>
        {fileError && <p role="alert" className="err">{fileError}</p>}
        {importer.isError && <p role="alert" className="err">{importer.error.message}</p>}
        {importer.isSuccess && (
          <p role="status">
            {importer.data.added} added, {importer.data.replaced} replaced, {importer.data.kept} kept
            {importer.data.rejected.length > 0 && `, ${importer.data.rejected.length} rejected: ${importer.data.rejected.join(' | ')}`}.
          </p>
        )}
      </section>
    </div>
  )
}
