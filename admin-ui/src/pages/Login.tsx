import { useState } from 'react'
import type { FormEvent } from 'react'
import { api } from '../api/client'
import { TOKEN_KEY } from '../api/client'
import { useAuth } from '../auth'

export function Login() {
  const { signIn, reviewer, setReviewer } = useAuth()
  const [token, setToken] = useState('')
  const [error, setError] = useState('')
  const [busy, setBusy] = useState(false)

  async function submit(e: FormEvent) {
    e.preventDefault()
    setBusy(true)
    setError('')
    // The token must be in place for the check call; keep it only if accepted.
    sessionStorage.setItem(TOKEN_KEY, token.trim())
    try {
      await api.status(1)
      signIn(token.trim())
    } catch (err) {
      sessionStorage.removeItem(TOKEN_KEY)
      setError(err instanceof Error ? err.message : 'Sign-in failed')
    } finally {
      setBusy(false)
    }
  }

  return (
    <main className="login">
      <h1>Bhakti review</h1>
      <form onSubmit={submit}>
        <label>
          Review token
          <input
            type="password"
            autoComplete="off"
            value={token}
            onChange={(e) => setToken(e.target.value)}
            required
            minLength={12}
          />
        </label>
        <label>
          Your name <span className="muted">(only needed with the shared token)</span>
          <input value={reviewer} onChange={(e) => setReviewer(e.target.value)} />
        </label>
        {error && (
          <p role="alert" className="err">
            {error}
          </p>
        )}
        <button className="primary" disabled={busy}>
          {busy ? 'Checking…' : 'Sign in'}
        </button>
      </form>
    </main>
  )
}
