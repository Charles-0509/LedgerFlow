import { defineConfig } from 'vite'
import vue from '@vitejs/plugin-vue'

const allowedHosts = (process.env.VITE_ALLOWED_HOSTS || '').split(',').map(host => host.trim()).filter(Boolean)

export default defineConfig({
  plugins: [vue()],
  build: {
    sourcemap: false,
    chunkSizeWarningLimit: 1200,
    rollupOptions: {
      output: {
        manualChunks(id) {
          if (id.includes('node_modules/echarts')) return 'charts'
          if (id.includes('node_modules/element-plus') || id.includes('node_modules/@element-plus')) return 'element'
          if (id.includes('node_modules/vue') || id.includes('node_modules/vue-router')) return 'vue'
          return undefined
        }
      }
    }
  },
  preview: {
    allowedHosts,
    headers: {
      'X-Content-Type-Options': 'nosniff',
      'X-Frame-Options': 'DENY',
      'Referrer-Policy': 'no-referrer',
      'Content-Security-Policy': "default-src 'self'; script-src 'self'; style-src 'self' 'unsafe-inline'; img-src 'self' data:; font-src 'self' data:; connect-src 'self'; object-src 'none'; base-uri 'self'; frame-ancestors 'none'; form-action 'self'"
    }
  },
  server: {
    allowedHosts,
    proxy: {
      '/api': {
        target: 'http://127.0.0.1:8080'
      }
    }
  }
})
