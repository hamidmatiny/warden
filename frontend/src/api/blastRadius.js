import { apiFetch } from './client.js'

export function buildBlastRadiusQuery(assetId, dependencyId) {
  const params = new URLSearchParams()
  if (dependencyId !== undefined && dependencyId !== null && String(dependencyId) !== '') {
    params.set('dependency_id', String(dependencyId))
  }
  const qs = params.toString()
  return `/api/v1/assets/${assetId}/blast_radius${qs ? `?${qs}` : ''}`
}

export async function getBlastRadius(assetId, dependencyId) {
  const body = await apiFetch(buildBlastRadiusQuery(assetId, dependencyId))
  return body.data
}
