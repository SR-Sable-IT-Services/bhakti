import { createContext, useCallback, useContext, useEffect, useMemo, useState } from 'react'
import type { ReactNode } from 'react'
import { TOKEN_KEY, UNAUTHORIZED_EVENT } from './api/client'

interface Auth {
  token: string
  reviewer: string
  setReviewer: (name: string) => void
  signIn: (token: string) => void
  signOut: () => void
}

const Ctx = createContext<Auth | null>(null)

export function AuthProvider({ children }: { children: ReactNode }) {
  const [token, setToken] = useState(() => sessionStorage.getItem(TOKEN_KEY) ?? '')
  const [reviewer, setReviewerState] = useState(() => localStorage.getItem('reviewer') ?? '')

  const signIn = useCallback((t: string) => {
    sessionStorage.setItem(TOKEN_KEY, t)
    setToken(t)
  }, [])
  const signOut = useCallback(() => {
    sessionStorage.removeItem(TOKEN_KEY)
    setToken('')
  }, [])
  const setReviewer = useCallback((name: string) => {
    localStorage.setItem('reviewer', name)
    setReviewerState(name)
  }, [])

  useEffect(() => {
    window.addEventListener(UNAUTHORIZED_EVENT, signOut)
    return () => window.removeEventListener(UNAUTHORIZED_EVENT, signOut)
  }, [signOut])

  const value = useMemo(
    () => ({ token, reviewer, setReviewer, signIn, signOut }),
    [token, reviewer, setReviewer, signIn, signOut],
  )
  return <Ctx.Provider value={value}>{children}</Ctx.Provider>
}

export function useAuth(): Auth {
  const v = useContext(Ctx)
  if (!v) throw new Error('useAuth outside AuthProvider')
  return v
}
