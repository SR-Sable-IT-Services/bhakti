import { QueryClient, QueryClientProvider } from '@tanstack/react-query'
import { HashRouter, NavLink, Route, Routes } from 'react-router-dom'
import { AuthProvider, useAuth } from './auth'
import { Browse } from './pages/Browse'
import { Dashboard } from './pages/Dashboard'
import { Dinvishesh } from './pages/Dinvishesh'
import { Login } from './pages/Login'
import { Review } from './pages/Review'

function Shell() {
  const { token, signOut } = useAuth()
  if (!token) return <Login />
  return (
    <>
      <header className="top">
        <strong>Bhakti review</strong>
        <nav>
          <NavLink to="/" end>
            Dashboard
          </NavLink>
          <NavLink to="/review">Review</NavLink>
          <NavLink to="/browse">Browse</NavLink>
          <NavLink to="/dinvishesh">Dinvishesh</NavLink>
          <a href="/admin/legacy.html" title="Voice, export and import, until they move here">
            More tools
          </a>
        </nav>
        <button className="link" onClick={signOut}>
          Sign out
        </button>
      </header>
      <main>
        <Routes>
          <Route path="/" element={<Dashboard />} />
          <Route path="/review" element={<Review />} />
          <Route path="/review/:period/:key/:rashi" element={<Review />} />
          <Route path="/browse" element={<Browse />} />
          <Route path="/dinvishesh" element={<Dinvishesh />} />
          <Route path="*" element={<p>Page not found.</p>} />
        </Routes>
      </main>
    </>
  )
}

export function createClient() {
  return new QueryClient({ defaultOptions: { queries: { retry: false, refetchOnWindowFocus: true } } })
}

// HashRouter keeps working under /admin (and /admin/) without server rewrites.
export default function App({ client = createClient() }: { client?: QueryClient }) {
  return (
    <QueryClientProvider client={client}>
      <AuthProvider>
        <HashRouter>
          <Shell />
        </HashRouter>
      </AuthProvider>
    </QueryClientProvider>
  )
}
