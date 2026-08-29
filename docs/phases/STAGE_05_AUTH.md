# Stage 05 — Auth (B4)

**Status:** Files written; operator must run bundle/rspec — counts unverified
**Date:** 2026-08-29

Devise + `devise-jwt` Bearer tokens for `/api/v1/*`. `Api::V1::BaseController`
already includes `ApiAuthenticatable`; that file was not edited. ADR-002 records
the choice and the rejected alternatives (Doorkeeper, `has_secure_password`-only,
session cookies).

## Counts

| Metric | Count | Source |
|--------|------:|--------|
| New migrations | 1 | `db/migrate/20260829150000_devise_create_users.rb` |
| User model | 1 | `app/models/user.rb` |
| Model spec `it` blocks | 13 | `spec/models/user_spec.rb` |
| Request spec `it` blocks | 10 | `spec/requests/api/v1/auth_spec.rb` |
| Total new `it` blocks | 23 | those two files |
| Examples passing | n/a | not run |

operator must run bundle/rspec — counts unverified

## How other request specs authenticate

Other agents **must not** stub `ApiAuthenticatable`. Include the shared
context and send `api_headers` on every protected call:

```ruby
require "rails_helper"

RSpec.describe "API v1 findings", type: :request do
  include_context "api auth"

  it "lists findings" do
    get "/api/v1/findings", headers: api_headers
  end
end
```

`spec/support/api_auth.rb` creates a `User`, signs a JWT via
`User#generate_jwt` (same encoder as login/register), and exposes:

- `api_user` — persisted User (`op@example.com` / `password123`)
- `api_token` — HS256 JWT with `sub` + `jti`
- `api_headers` — `Authorization: Bearer <jwt>` plus JSON Content-Type / Accept

A missing or junk Bearer token must 401 with
`{ "error": { "code": "unauthorized", "message": "..." } }`.
`GET /api/v1/auth/me` is the in-tree protected probe; scans/findings/assets
controllers inherit the same `before_action` from `BaseController`.

## Files created or replaced

- `app/models/user.rb`
- `db/migrate/20260829150000_devise_create_users.rb`
- `app/controllers/concerns/api_authenticatable.rb` (replaced no-op)
- `app/controllers/api/v1/auth_controller.rb`
- `config/initializers/devise.rb`
- `config/routes/api_v1_auth.rb` (replaced comment-only file)
- `spec/models/user_spec.rb`
- `spec/requests/api/v1/auth_spec.rb`
- `spec/support/api_auth.rb` (replaced pending-b4 stub)
- `spec/factories/users.rb`
- `docs/adr/002-devise-jwt-auth.md`
- `docs/adr/index.md` (ADR-002 row only)
- `docs/phases/STAGE_05_AUTH.md`

## Intentionally not created / not edited

- `Gemfile` (devise + devise-jwt already present, `require: false`)
- `app/controllers/api/v1/base_controller.rb` and other API controllers
- `config/routes.rb` (already `draw :api_v1_auth`)
- `docs/api/CONTRACT.md`
- Domain models, ingest/search/graph, jobs, frontend, Docker
- `config/initializers/devise_jwt.rb` (JWT config lives in `devise.rb`)

## Commands run by this agent

None that install gems or run the suite. Did **not** run `bundle`, `rspec`,
`rails db:migrate`, or Docker.
