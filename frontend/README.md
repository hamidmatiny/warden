# Warden frontend

Vue 3 (Composition API) + Vite + Vue Router client for the Warden findings API. Standalone demo uses [MSW](https://mswjs.io/) so you can triage findings and draw a blast-radius graph without Rails.

## Scripts

```bash
npm install
npm run dev    # http://localhost:9417
npm test       # vitest (jsdom)
npm run build
```

`dev` binds **9417** (`strictPort`). That sits in the Warden port block (9400–9499).

## MSW vs real API

| Mode | Env | What happens |
|------|-----|----------------|
| Standalone (default) | `VITE_USE_MSW` unset or not `'false'`; `VITE_API_BASE_URL` empty | `main.js` starts the MSW worker. `fetch('/api/v1/...')` stays same-origin and is mocked. |
| Phase D / live Rails | `VITE_USE_MSW=false` and `VITE_API_BASE_URL=http://localhost:9400` | Worker is skipped. The adapter prefixes every path with the Rails origin. |
| Compose image | `VITE_USE_MSW=false`, empty base URL | Built into `public/spa/` and served from Rails at `http://localhost:9400`. |

Copy `.env.example` to `.env` when you need to override defaults.

MSW login accepts **any password** for `op@example.com`. Seed findings use real public CVEs only: CVE-2021-44228 (log4j-core 2.14.1), CVE-2022-22965 (spring-webmvc), CVE-2023-38545 (curl).

The adapter stores the JWT in memory and `localStorage` key `warden_token`, and sends `Authorization: Bearer <token>` on every request. Errors are expected as `{ error: { code, message } }`.

## Routes

- `/login`
- `/findings` — table + filters (`severity`, `status`, `asset_id`, `cve_id`, `q`, paging)
- `/findings/:id` — full FindingResource + status PATCH (`open` \| `remediated` \| `accepted_risk`)
- `/findings/:id/blast-radius` — vis-network graph from `GET /api/v1/assets/:id/blast_radius?dependency_id=`

After `npm install`, generate the service worker once if it is missing:

```bash
npx msw init public --save
```
