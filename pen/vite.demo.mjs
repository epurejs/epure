import { defineConfig } from 'vite'
import { maiaPublic } from './vite.maia.mjs'

// The pen's playground and its play page, built into the editor's docs:
//   docs/dist/pen-demo/index.html and docs/dist/pen-demo/play.html

export default defineConfig({
  base: './',
  publicDir: maiaPublic,
  build: {
    outDir: '../editor/docs/dist/pen-demo',
    emptyOutDir: true,
    rollupOptions: { input: { index: 'index.html', play: 'play.html' } },
  },
})
