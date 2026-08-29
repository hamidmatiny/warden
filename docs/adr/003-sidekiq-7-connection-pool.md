# ADR 003 — Sidekiq 7.3 and connection_pool 2.5

**Status:** Accepted
**Date:** 2026-08
**Phases:** 3 (search), 4 (graph) — recorded after live ES/Neo4j request specs ran

## Context

Blast radius uses `neo4j-ruby-driver` 4.4.6 (ADR-001) on the project Ruby pin
**3.3.5**. That driver constructs `ConnectionPool::TimedStack` with a positional
`size` argument.

`connection_pool` 3.x changed `TimedStack#initialize` to keyword-only
(`size:`). With 3.0.2 installed, opening a Bolt driver raised
`ArgumentError: wrong number of arguments (given 1, expected 0)` and the
`:neo4j` request specs never reached a live `RETURN 1`.

Sidekiq 8 requires `connection_pool >= 3.0.0`. neo4j-ruby-driver **6.2.x**
accepts pool 3, but it requires **Ruby >= 3.4.0**, which this repo does not
use.

## Decision

Pin **`connection_pool ~> 2.5.5`** and **`sidekiq ~> 7.3`** (resolved:
2.5.5 and 7.3.10). Keep `neo4j-ruby-driver` 4.4.6 and Ruby 3.3.5.

Do not treat Sidekiq 7 as an unattended leftover. Bump to Sidekiq 8 only when
the Neo4j driver can use `connection_pool` 3 without changing the Ruby pin,
or when the Ruby pin itself moves to 3.4+ and we take driver 6.

## Alternatives considered

| Option | Why not |
|--------|---------|
| Sidekiq 8 + `connection_pool` 3 + driver 4.4.6 | Driver 4.4 still calls `TimedStack.new(size)`. Bolt cannot open. |
| neo4j-ruby-driver 6.2 + Sidekiq 8 | Requires Ruby >= 3.4. Silent Ruby bump is out of scope. |
| Monkey-patch `TimedStack#initialize` | Hides the constraint; breaks on the next pool 3 patch. |

## Consequences

**Gains**

- Live Bolt at `localhost:9467` works (`RETURN 1` and Cypher blast radius).
- Sidekiq 7.3 still drives Active Job (`:sidekiq`) against Redis on 9479.

**Trade-offs (accepted)**

- Not on latest Sidekiq 8 until the driver/Ruby pair changes.
- Schema Cypher (`CREATE CONSTRAINT`) stays in a separate write from data
  MERGEs (Neo4j 5); that is independent of this pin.

## Compliance

- Gemfile must keep `sidekiq ~> 7.3` and `connection_pool ~> 2.5.5` together.
- Do not float Sidekiq to 8.x without a new ADR (or an update here) that names
  the driver and Ruby versions that made pool 3 safe.
