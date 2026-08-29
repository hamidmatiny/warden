<script setup>
import { useRoute, useRouter } from 'vue-router'
import { logout } from './api/auth.js'
import { getToken } from './api/client.js'

const route = useRoute()
const router = useRouter()

function onLogout() {
  logout()
  router.push('/login')
}
</script>

<template>
  <div class="app-shell">
    <header class="app-header">
      <router-link class="brand" to="/findings">
        <strong>Warden</strong>
        <span>findings + blast radius</span>
      </router-link>
      <nav class="nav-links" v-if="route.path !== '/login'">
        <router-link to="/findings">Findings</router-link>
        <button v-if="getToken()" class="btn" type="button" @click="onLogout">Log out</button>
      </nav>
    </header>
    <main class="app-main">
      <router-view />
    </main>
  </div>
</template>
