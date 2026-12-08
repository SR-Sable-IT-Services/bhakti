import { QueryClient, QueryClientProvider } from '@tanstack/react-query'
import { HashRouter, NavLink, Route, Routes, useLocation } from 'react-router-dom'
import { AuthProvider, useAuth } from './auth'
import { Browse } from './pages/Browse'
import { Dashboard } from './pages/Dashboard'
import { Dinvishesh } from './pages/Dinvishesh'
import { History } from './pages/History'
import { Login } from './pages/Login'
import { Review } from './pages/Review'
import { Tools } from './pages/Tools'

const TITLES: Record<string, string> = {
  '/': 'Dashboard',
  '/review': 'Review drafts',
  '/browse': 'Browse and fix',
  '/dinvishesh': 'Dinvishesh',
  '/history': 'History',
  '/tools': 'Tools',
}

function PageTitle() {
  const { pathname } = useLocation()
  const base = '/' + pathname.split('/')[1]
  return <h1 className="page-title">{TITLES[base] ?? 'Bhakti review'}</h1>
}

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
          <NavLink to="/history">History</NavLink>
          <NavLink to="/tools">Tools</NavLink>
        </nav>
        <button className="link" onClick={signOut}>
          Sign out
        </button>
      </header>
      <main>
        <PageTitle />
        <Routes>
          <Route path="/" element={<Dashboard />} />
          <Route path="/review" element={<Review />} />
          <Route path="/review/:period/:key/:rashi" element={<Review />} />
          <Route path="/browse" element={<Browse />} />
          <Route path="/dinvishesh" element={<Dinvishesh />} />
          <Route path="/history" element={<History />} />
          <Route path="/tools" element={<Tools />} />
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
