# Stage 03 — Elasticsearch findings search (B2)

**Status:** Files written; this is the real ES path (no Postgres `LIKE` / `Finding.where` primary search). Operator must run rspec — counts unverified.
**Date:** 2026-08-29

`GET /api/v1/findings` builds a real Elasticsearch `bool` query (`filter` `term` + `multi_match` for `q`) against `warden_findings` (`warden_findings_test` in test). `IndexFindingJob` is no longer a no-op: it upserts the finding document, or deletes it when the row is gone. List IDs come from ES; Postgres is loaded by those IDs only to fill FindingResource fields. There is no silent Postgres fallback.

Tagged request examples (`:elasticsearch`) pending/skip with `operator: start compose elasticsearch` when `ENV["ELASTICSEARCH_URL"]` is unset. Show/PATCH specs run against Postgres and assert `IndexFindingJob` enqueue (`queue_adapter :test`).

## Counts (from reading files)

| Metric | Count | Source |
|--------|------:|--------|
| Search service files | 5 | `app/services/search/` |
| Request spec file | 1 | `spec/requests/api/v1/findings_spec.rb` |
| Job spec file | 1 | `spec/jobs/index_finding_job_spec.rb` |
| Service spec files | 4 | `spec/services/search/` |
| `it` examples (all B2 specs) | 33 | grep of `it "` in the files below |
| `it` in FindingsQuery spec | 9 | `spec/services/search/findings_query_spec.rb` |
| `it` in IndexMapping spec | 3 | `spec/services/search/index_mapping_spec.rb` |
| `it` in Document spec | 1 | `spec/services/search/document_spec.rb` |
| `it` in FindingResource spec | 2 | `spec/services/search/finding_resource_spec.rb` |
| `it` in IndexFindingJob spec | 3 | `spec/jobs/index_finding_job_spec.rb` |
| `it` in findings request spec | 15 | 8 tagged `:elasticsearch` + 2 show + 5 patch |
| Examples passing | n/a | not run |

operator must run rspec (and compose Elasticsearch for tagged specs) — counts unverified

## Query body

```ruby
{
  track_total_hits: true,
  query: {
    bool: {
      filter: [
        { term: { severity: "..." } },   # if present
        { term: { status: "..." } },
        { term: { asset_id: "..." } },
        { term: { cve_id: "..." } }
      ],
      must: [
        { multi_match: { query: q, fields: %w[description cve_id package_name asset_name] } }
      ]
    }
  },
  from: (page - 1) * per_page,
  size: per_page
}
```

Defaults: `page` 1, `per_page` 25. Empty `bool` when no filters/`q`. Client URL: `ENV["ELASTICSEARCH_URL"]` or `http://localhost:9420`.

## Files created or replaced

- `config/initializers/elasticsearch.rb` — `require "elasticsearch"`; URL from ENV (default `http://localhost:9420`)
- `app/services/search/client.rb`
- `app/services/search/index_mapping.rb` — `Search::IndexMapping.ensure!`
- `app/services/search/document.rb`
- `app/services/search/findings_query.rb`
- `app/services/search/finding_resource.rb` — CONTRACT FindingResource
- `app/jobs/index_finding_job.rb` — **replaced no-op** with real upsert/delete
- `app/controllers/api/v1/findings_controller.rb` — index / show / update
- `config/routes/api_v1_findings.rb` — `resources :findings, only: %i[index show update]`
- `spec/services/search/findings_query_spec.rb`
- `spec/services/search/index_mapping_spec.rb`
- `spec/services/search/document_spec.rb`
- `spec/services/search/finding_resource_spec.rb`
- `spec/jobs/index_finding_job_spec.rb`
- `spec/requests/api/v1/findings_spec.rb`
- `docs/phases/STAGE_03_SEARCH.md` (this file)

## Intentionally not created (owned elsewhere)

- Ingest services, `scans_controller`, `assets_controller`
- Graph jobs/services, User/Devise, Gemfile, frontend, Docker, `CONTRACT.md`, `config/routes.rb`

## Commands run by this agent

Did **not** run `bundle`, `rspec`, or Docker. Operator must run rspec (and compose Elasticsearch for tagged specs).
