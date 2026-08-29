import path from 'node:path'
import { fileURLToPath } from 'node:url'
import { defineConfig } from 'vitest/config'
import vue from '@vitejs/plugin-vue'

const frontendRoot = path.dirname(fileURLToPath(import.meta.url))

export default defineConfig(({ command }) => ({
  plugins: [vue()],
  base: command === 'build' ? '/spa/' : '/',
  server: {
    port: 9417,
    strictPort: true,
    host: true,
  },
  preview: {
    port: 9417,
    strictPort: true,
  },
  build: {
    outDir: path.resolve(frontendRoot, '../public/spa'),
    emptyOutDir: true,
    rollupOptions: {
      // index.html is the entry so the compose image gets a real SPA shell
      // at public/spa/index.html (scripts/hrefs keep the /spa/ base).
      output: {
        entryFileNames: 'warden.js',
        chunkFileNames: 'warden-[name].js',
        assetFileNames: 'warden[extname]',
      },
    },
  },
  test: {
    environment: 'jsdom',
  },
}))
