import { fileURLToPath } from 'node:url'
import { defineConfig, type PluginOption } from 'vite'
import vue from '@vitejs/plugin-vue'

const resourceHtml = fileURLToPath(new URL('../sky_phone_carplay/source/html', import.meta.url))

export default defineConfig(async ({ command, isPreview }) => {
  const plugins: PluginOption[] = [vue()]
  if (command === 'serve' && !isPreview) {
    const { default: VueDevTools } = await import('vite-plugin-vue-devtools')
    plugins.push(VueDevTools({ appendTo: 'src/main.ts' }))
  }
  return {
    plugins,
    base: './',
    server: {
      port: 5178,
      strictPort: true,
    },
    build: {
      outDir: resourceHtml,
      emptyOutDir: true,
      target: 'chrome103',
      sourcemap: false,
    },
  }
})
