const TOKEN_KEY = 'warden_token'

let memoryToken = null

function readStoredToken() {
  if (typeof localStorage === 'undefined') return null
  return localStorage.getItem(TOKEN_KEY)
}

export function getToken() {
  if (memoryToken) return memoryToken
  memoryToken = readStoredToken()
  return memoryToken
}

export function setToken(token) {
  memoryToken = token || null
  if (typeof localStorage === 'undefined') return
  if (token) localStorage.setItem(TOKEN_KEY, token)
  else localStorage.removeItem(TOKEN_KEY)
}

export function apiBaseUrl() {
  return import.meta.env.VITE_API_BASE_URL || ''
}

export function apiUrl(path) {
  return `${apiBaseUrl()}${path}`
}

export class ApiError extends Error {
  constructor({ code, message, status }) {
    super(message)
    this.name = 'ApiError'
    this.code = code
    this.status = status
  }
}

function parseErrorEnvelope(body, status) {
  const error = body && body.error
  return new ApiError({
    code: (error && error.code) || 'unprocessable',
    message: (error && error.message) || 'Request failed',
    status,
  })
}

export async function apiFetch(path, options = {}) {
  const headers = {
    Accept: 'application/json',
    ...(options.body ? { 'Content-Type': 'application/json' } : {}),
    ...(options.headers || {}),
  }

  const token = getToken()
  if (token) headers.Authorization = `Bearer ${token}`

  const response = await fetch(apiUrl(path), {
    ...options,
    headers,
  })

  let body = null
  const text = await response.text()
  if (text) {
    try {
      body = JSON.parse(text)
    } catch {
      body = null
    }
  }

  if (!response.ok) {
    throw parseErrorEnvelope(body, response.status)
  }

  return body
}
