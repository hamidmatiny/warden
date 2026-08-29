# ADR 002 — Devise + devise-jwt Bearer tokens

**Status:** Accepted
**Date:** 2026-08
**Phases:** 5 (auth)

## Context

Every `/api/v1/*` route except register, login, and `GET /up` must require
`Authorization: Bearer <jwt>` (see `docs/api/CONTRACT.md`). The Vue client is a
separate origin (`localhost:9417` vs API `localhost:9400`); CORS already exposes
the `Authorization` header.

Warden is a single-operator portfolio demo: one User, no RBAC, no refresh-token
rotation, no OAuth clients. Auth must still be a real library path (hashed
passwords + signed JWTs + revocation), not a hardcoded header check.

The Rails application module is also named `Warden`. That collides in name only
with the `warden` gem Devise depends on; the modules merge (`Warden::Application`
vs `Warden::Manager` / `Warden::JWTAuth`).

## Decision

**Devise + `devise-jwt`**, Bearer access tokens, JTI revocation.

- `User` uses `:database_authenticatable`, `:registerable`, `:jwt_authenticatable`
  with `Devise::JWT::RevocationStrategies::JTIMatcher`.
- Columns: `email`, `encrypted_password`, `jti` (unique).
- `POST /api/v1/auth/register` (201) and `POST /api/v1/auth/login` (200) return
  `{ "data": { "email", "token" } }` and set `Authorization: Bearer <jwt>`.
- `ApiAuthenticatable` (included by `Api::V1::BaseController`) reads the Bearer
  token, decodes it with `Warden::JWTAuth::TokenDecoder`, loads the user, checks
  `jti`, and sets `current_user`. Failures are
  `{ "error": { "code": "unauthorized", "message": "..." } }` with HTTP 401.
- `AuthController` skips `authenticate_api_user!` on `:login` and `:register`.
  `GET /api/v1/auth/me` is a protected probe; every other API controller inherits
  the concern via `BaseController` and must send `api_headers`.

Password hashing is bcrypt via Devise. Tokens are HS256, secret
`DEVISE_JWT_SECRET_KEY` (falls back to `secret_key_base`). TTL: 1 day.

## Alternatives considered

| Option | Why not |
|--------|---------|
| Doorkeeper (OAuth2) | Client credentials, authorize codes, and token tables are the right shape for third-party APIs. This app has one first-party Vue client and two form posts. The extra grant machinery would not show up in the contract and would inflate Stage 5. |
| `has_secure_password` only | Enough for bcrypt, not for a standard JWT issuance/revocation path. We would hand-roll claims, expiry, and `jti` and then have to defend that in review. Devise + devise-jwt is the locked Stage 0 choice. |
| Session cookies | Cross-origin SPA (`9417` → `9400`) plus `credentials: true` cookie CSRF is a worse fit than Bearer. The contract already specifies `Authorization: Bearer`. Navigational Devise sessions are disabled (`navigational_formats = []`). |

## Consequences

**Gains**

- Request specs for scans/findings/assets include `api auth` and send a real
  JWT; they do not stub `ApiAuthenticatable`.
- Revocation is a column update (`jti`), not a denylist table.
- Interview mapping is literal: Devise + JWT Bearer, same envelope as the rest
  of the API.

**Trade-offs (accepted)**

- App module name `Warden` overlaps the Devise dependency; documented, not
  renamed (would touch `application.rb`, which this stage does not own).
- Access tokens are not rotated or refreshed. Logout is “change `jti`” if we
  add it later; v1 has no logout route.
- Custom `AuthController` instead of `devise_for` sessions/registrations, so
  `Warden::JWTAuth` mappings are set in the initializer rather than by Devise
  route helpers.
- bcrypt cost is 1 in test, 12 elsewhere.

## Compliance

- Register/login bodies and the 401 envelope match `docs/api/CONTRACT.md`.
- Token is in `data.token` **and** the `Authorization` response header.
- No other API controller is edited; they inherit `ApiAuthenticatable` from
  `BaseController`.
- New auth schemes require a new ADR; do not silently swap session cookies or
  Doorkeeper.
