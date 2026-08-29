# Phase C notes — Warden frontend

Vue 3 + Composition API + Vite + Vue Router + Vitest + MSW. Graph library: **vis-network** (canvas `Network`, not a list).

## Components

| File | Role |
|------|------|
| `src/App.vue` | Shell, nav, logout |
| `src/components/FindingFilters.vue` | severity / status / asset_id / cve_id / q; emits `change` |
| `src/components/FindingsTable.vue` | columns id, cve_id, severity, status, asset, package, version |
| `src/components/FindingStatusForm.vue` | PATCH actions `open` \| `remediated` \| `accepted_risk` |
| `src/components/BlastRadiusGraph.vue` | vis-network renderer from contract `nodes` / `edges` |
| `src/views/LoginView.vue` | login/register; adapter stores Bearer token |
| `src/views/FindingsView.vue` | list + filters → `GET /api/v1/findings` |
| `src/views/FindingDetailView.vue` | full FindingResource + status PATCH |
| `src/views/BlastRadiusView.vue` | `GET /api/v1/assets/:id/blast_radius?dependency_id=` |

Helpers: `src/api/{client,auth,findings,blastRadius}.js`, `src/graph/toVisGraph.js`, `src/mocks/{handlers,browser,data}.js`.

## Test files (3)

- `src/components/__tests__/FindingFilters.spec.js` — filter emit + `buildFindingsQuery`
- `src/components/__tests__/FindingStatusForm.spec.js` — status action emit
- `src/components/__tests__/BlastRadiusGraph.spec.js` — graph receives mapped nodes/edges

## Vitest

```
 Test Files  3 passed (3)
      Tests  6 passed (6)
   Start at  16:08:43
   Duration  540ms (transform 116ms, setup 0ms, collect 310ms, tests 52ms, environment 678ms, prepare 124ms)
```
