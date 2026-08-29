import { apiFetch, setToken } from './client.js'

export async function login(email, password) {
  const body = await apiFetch('/api/v1/auth/login', {
    method: 'POST',
    body: JSON.stringify({ user: { email, password } }),
  })
  setToken(body.data.token)
  return body.data
}

export async function register(email, password) {
  const body = await apiFetch('/api/v1/auth/register', {
    method: 'POST',
    body: JSON.stringify({ user: { email, password } }),
  })
  setToken(body.data.token)
  return body.data
}

export function logout() {
  setToken(null)
}
