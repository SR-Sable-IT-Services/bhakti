/// <reference types="vitest/config" />
import react from '@vitejs/plugin-react'
import { defineConfig } from 'vite'

// The built files are served by the Spring jar under /admin/.
// In development `npm run dev` proxies the API to the real backend; point BHAKTI_BACKEND at a local jar
// (for example http://127.0.0.1:8787) to work against that instead.
const backend = process.env.BHAKTI_BACKEND ?? 'https://products.quantum-stack.com'
const proxy = { target: backend, changeOrigin: true }

export default defineConfig({
  base: '/admin/',
  plugins: [react()],
  server: { proxy: { '/admin/api': proxy, '/v1': proxy } },
  test: {
    environment: 'jsdom',
    setupFiles: ['./src/test/setup.ts'],
    globals: true,
  },
})
