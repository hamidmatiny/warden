import { apiFetch } from './client.js'

const QUERY_KEYS = ['severity', 'status', 'asset_id', 'cve_id', 'q', 'page', 'per_page']

export function buildFindingsQuery(filters = {}) {
  const params = new URLSearchParams()
  for (const key of QUERY_KEYS) {
    const value = filters[key]
    if (value !== undefined && value !== null && String(value).trim() !== '') {
      params.set(key, String(value))
    }
  }
  const qs = params.toString()
  return qs ? `/api/v1/findings?${qs}` : '/api/v1/findings'
}

export async function listFindings(filters = {}) {
  return apiFetch(buildFindingsQuery(filters))
}

export async function getFinding(id) {
  const body = await apiFetch(`/api/v1/findings/${id}`)
  return body.data
}

export async function patchFinding(id, status) {
  const body = await apiFetch(`/api/v1/findings/${id}`, {
    method: 'PATCH',
    body: JSON.stringify({ finding: { status } }),
  })
  return body.data
}
