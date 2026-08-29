import { createApp } from 'vue'
import App from './App.vue'
import router from './router.js'
import './styles/main.css'

async function boot() {
  if (import.meta.env.VITE_USE_MSW !== 'false') {
    const { worker } = await import('./mocks/browser.js')
    await worker.start({
      onUnhandledRequest: 'bypass',
      serviceWorker: { url: '/mockServiceWorker.js' },
    })
  }

  createApp(App).use(router).mount('#app')
}

boot()
