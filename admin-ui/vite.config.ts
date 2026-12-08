/// <reference types="vitest/config" />
import react from '@vitejs/plugin-react'
import { defineConfig } from 'vite'

// The built files are served by the Spring jar under /admin/.
// In development `npm run dev` proxies the API to a locally running jar.
const backend = process.env.BHAKTI_BACKEND ?? 'http://127.0.0.1:8787'

export default defineConfig({
  base: '/admin/',
  plugins: [react()],
  server: { proxy: { '/admin/api': backend, '/v1': backend } },
  test: {
    environment: 'jsdom',
    setupFiles: ['./src/test/setup.ts'],
    globals: true,
  },
})
