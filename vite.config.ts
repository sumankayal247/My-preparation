/// <reference types="vitest/config" />
import react from '@vitejs/plugin-react'
import { defineConfig } from 'vite'

// Relative base so the same build works on GitHub Pages (/My-preparation/), a custom domain, or a local preview.
export default defineConfig({
  base: './',
  plugins: [react()],
  test: { environment: 'jsdom', globals: true, setupFiles: ['./src/tests/setup.ts'] },
})
