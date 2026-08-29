import { createRouter, createWebHistory } from 'vue-router'
import { getToken } from './api/client.js'
import LoginView from './views/LoginView.vue'
import FindingsView from './views/FindingsView.vue'
import FindingDetailView from './views/FindingDetailView.vue'
import BlastRadiusView from './views/BlastRadiusView.vue'

const router = createRouter({
  history: createWebHistory(),
  routes: [
    { path: '/', redirect: '/findings' },
    { path: '/login', component: LoginView },
    { path: '/findings', component: FindingsView, meta: { requiresAuth: true } },
    { path: '/findings/:id', component: FindingDetailView, meta: { requiresAuth: true } },
    {
      path: '/findings/:id/blast-radius',
      component: BlastRadiusView,
      meta: { requiresAuth: true },
    },
    { path: '/:pathMatch(.*)*', redirect: '/findings' },
  ],
})

router.beforeEach((to) => {
  const authed = Boolean(getToken())
  if (to.meta.requiresAuth && !authed) {
    return { path: '/login', query: { redirect: to.fullPath } }
  }
  if (to.path === '/login' && authed) {
    return { path: '/findings' }
  }
  return true
})

export default router
