import { http, HttpResponse } from 'msw'
import { cloneFinding, createSeed, filterGraphByDependency } from './data.js'

const STATUSES = new Set(['open', 'remediated', 'accepted_risk'])

let store = createSeed()

export function resetMockStore() {
  store = createSeed()
}

function error(status, code, message) {
  return HttpResponse.json({ error: { code, message } }, { status })
}

function requireAuth(request) {
  const header = request.headers.get('Authorization') || ''
  if (!header.startsWith('Bearer ') || header.slice(7).trim() === '') {
    return error(401, 'unauthorized', 'Missing or invalid bearer token')
  }
  return null
}

function parseUserBody(body) {
  const user = body && body.user
  const email = user && typeof user.email === 'string' ? user.email.trim() : ''
  const password = user && typeof user.password === 'string' ? user.password : ''
  return { email, password }
}

function tokenFor(email) {
  return `mock.warden.token.${encodeURIComponent(email)}`
}

function matchesQuery(finding, q) {
  const hay = [
    finding.cve_id,
    finding.description,
    finding.severity,
    finding.status,
    finding.asset.name,
    finding.dependency.name,
    finding.dependency.version,
  ]
    .join(' ')
    .toLowerCase()
  return hay.includes(q.toLowerCase())
}

export const handlers = [
  http.post('/api/v1/auth/login', async ({ request }) => {
    const { email, password } = parseUserBody(await request.json().catch(() => ({})))
    if (!email || !password) {
      return error(422, 'validation_failed', 'email and password are required')
    }
    const known = store.users.some((user) => user.email === email)
    if (!known) {
      return error(401, 'unauthorized', 'Invalid email or password')
    }
    return HttpResponse.json({ data: { email, token: tokenFor(email) } })
  }),

  http.post('/api/v1/auth/register', async ({ request }) => {
    const { email, password } = parseUserBody(await request.json().catch(() => ({})))
    if (!email || !password) {
      return error(422, 'validation_failed', 'email and password are required')
    }
    if (!store.users.some((user) => user.email === email)) {
      store.users.push({ email })
    }
    return HttpResponse.json({ data: { email, token: tokenFor(email) } }, { status: 201 })
  }),

  http.get('/api/v1/findings', ({ request }) => {
    const denied = requireAuth(request)
    if (denied) return denied

    const url = new URL(request.url)
    const severity = url.searchParams.get('severity')
    const status = url.searchParams.get('status')
    const assetId = url.searchParams.get('asset_id')
    const cveId = url.searchParams.get('cve_id')
    const q = url.searchParams.get('q')
    const page = Math.max(1, Number(url.searchParams.get('page') || 1) || 1)
    const perPage = Math.max(1, Number(url.searchParams.get('per_page') || 25) || 25)

    let rows = store.findings.map(cloneFinding)
    if (severity) rows = rows.filter((row) => row.severity === severity)
    if (status) rows = rows.filter((row) => row.status === status)
    if (assetId) rows = rows.filter((row) => String(row.asset.id) === String(assetId))
    if (cveId) rows = rows.filter((row) => row.cve_id === cveId)
    if (q) rows = rows.filter((row) => matchesQuery(row, q))

    const total = rows.length
    const start = (page - 1) * perPage
    const data = rows.slice(start, start + perPage)

    return HttpResponse.json({
      data,
      meta: { total, page, per_page: perPage },
    })
  }),

  http.get('/api/v1/findings/:id', ({ request, params }) => {
    const denied = requireAuth(request)
    if (denied) return denied

    const row = store.findings.find((finding) => String(finding.id) === String(params.id))
    if (!row) return error(404, 'not_found', 'Finding not found')
    return HttpResponse.json({ data: cloneFinding(row) })
  }),

  http.patch('/api/v1/findings/:id', async ({ request, params }) => {
    const denied = requireAuth(request)
    if (denied) return denied

    const row = store.findings.find((finding) => String(finding.id) === String(params.id))
    if (!row) return error(404, 'not_found', 'Finding not found')

    const body = await request.json().catch(() => ({}))
    const status = body && body.finding && body.finding.status
    if (!STATUSES.has(status)) {
      return error(422, 'validation_failed', 'status must be open, remediated, or accepted_risk')
    }

    row.status = status
    if (status === 'remediated' || status === 'accepted_risk') {
      row.resolved_at = new Date().toISOString()
    } else {
      row.resolved_at = null
    }

    return HttpResponse.json({ data: cloneFinding(row) })
  }),

  http.get('/api/v1/assets/:id/blast_radius', ({ request, params }) => {
    const denied = requireAuth(request)
    if (denied) return denied

    const graph = store.graphs[String(params.id)]
    if (!graph) return error(404, 'not_found', 'Asset not found')

    const url = new URL(request.url)
    const dependencyId = url.searchParams.get('dependency_id')
    const data = filterGraphByDependency(graph, dependencyId)
    if (!data) return error(404, 'not_found', 'Dependency not found on asset')

    return HttpResponse.json({ data: JSON.parse(JSON.stringify(data)) })
  }),
]
