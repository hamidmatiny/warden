<script setup>
import { ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { login, register } from '../api/auth.js'

const router = useRouter()
const route = useRoute()

const email = ref('op@example.com')
const password = ref('')
const mode = ref('login')
const error = ref('')
const pending = ref(false)

async function submit() {
  error.value = ''
  pending.value = true
  try {
    const action = mode.value === 'register' ? register : login
    await action(email.value, password.value)
    router.push(route.query.redirect || '/findings')
  } catch (err) {
    error.value = err.message || 'Sign-in failed'
  } finally {
    pending.value = false
  }
}
</script>

<template>
  <section class="card auth-card">
    <h1>{{ mode === 'register' ? 'Create operator' : 'Sign in' }}</h1>
    <p class="muted">Local demo operator: <code>op@example.com</code> / <code>password123</code></p>
    <p v-if="error" class="banner error" data-testid="auth-error">{{ error }}</p>
    <form class="auth-form" @submit.prevent="submit">
      <div class="field">
        <label for="email">Email</label>
        <input id="email" data-testid="auth-email" v-model="email" type="email" autocomplete="username" required />
      </div>
      <div class="field">
        <label for="password">Password</label>
        <input
          id="password"
          data-testid="auth-password"
          v-model="password"
          type="password"
          autocomplete="current-password"
          required
        />
      </div>
      <button class="btn primary" type="submit" data-testid="auth-submit" :disabled="pending">
        {{ pending ? 'Working…' : mode === 'register' ? 'Register' : 'Sign in' }}
      </button>
    </form>
    <p class="muted" style="margin-top: 1rem">
      <button class="btn" type="button" @click="mode = mode === 'login' ? 'register' : 'login'">
        {{ mode === 'login' ? 'Need an account?' : 'Have an account?' }}
      </button>
    </p>
  </section>
</template>
