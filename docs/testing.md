# Testing

## Kinds of tests

| What | Where | Notes |
|---|---|---|
| Domain | `spec/contexts/<context>/domain/` | No database, no Rails (`require "spec_helper"` and `require "support/domain"`), fastest |
| Command handlers | `spec/contexts/<context>/application/` | Against an in-memory implementation of the port |
| Repositories and query handlers | `spec/contexts/<context>/infrastructure/` | With the database |
| Components | `spec/components/` or `spec/contexts/<context>/ui/` | `render_inline` |
| Request | `spec/requests/` | Controller + Turbo/HTML, no browser |
| E2E | `e2e/` | Playwright, critical paths only |

The `spec/` structure mirrors `app/`.

## Rules

- TDD: red test, minimal code, refactor.
- A test describes behavior ("when the order is empty it rejects"), not implementation.
- Mock ports (boundaries), not domain classes.
- Keep FactoryBot factories small and minimal; case-specific data belongs in the test.
- A test does not depend on order or on global state.
- No `sleep`; in E2E wait for UI state (Playwright auto-waiting).

## E2E (Playwright)

- Lives in `e2e/` (its own `package.json`; Node 22 via `nvm use`). Not part of `bin/ci`; GitLab CI runs it as its own `e2e` job (`.gitlab-ci.yml`), which keeps the Playwright report and traces as artifacts for a week. GitHub Actions does not run it yet.
- First-time setup: `cd e2e && npm install && npm run install:browsers` (downloads Chromium).
- Run: `cd e2e && npm test`. Playwright prepares the E2E database and starts the Rails test server on port 3101 itself (see `e2e/playwright.config.ts`). PostgreSQL must be running.
- Set up data with `bin/rails runner` or an endpoint available only in `test`, not through the UI. The `bin/rails runner` process cannot broadcast to the server's browsers, so seed before opening the page; a live-update test makes its change in a browser.
- In a live-update test, wait for `turbo-cable-stream-source[connected]` in the watching tab before making the change; a broadcast sent before the subscription is lost.
- Prefer role/label locators; no `sleep`, rely on auto-waiting and web-first assertions.
- The `e2e-writer` agent writes tests here; `e2e/tests/health.spec.ts` is the smoke test.

### How the E2E server differs from development

The server runs with `RAILS_ENV=test`. The Playwright config adjusts what would break a browser flow or leak into RSpec. `E2E_SERVER=1` (set in `e2e/support/env.ts` for the server and for every `bin/rails runner` call) selects:

- Action Cable: the `async` adapter, so live updates reach other tabs. RSpec runs without the variable and keeps the `test` adapter.
- Database: `sztruksowa_e2e` instead of RSpec's `sztruksowa_test`, so rows left by a failed E2E run cannot break `bin/ci`. A `DATABASE_URL` that names a database overrides both, so leave the name out of it. The E2E server and `bin/rails` commands with `E2E_SERVER=1` refuse to boot if that would point them at another database (`config/initializers/e2e_database_guard.rb`).

Before starting the server, Playwright also runs:

- `bin/rails db:test:prepare`, which creates the E2E database or empties it and loads `db/schema.rb`.
- `bin/rails tailwindcss:build` for the CSS.

A server already listening on port 3101 is reused outside CI, and neither step runs then. Start such a server yourself with the same variables, after preparing the database: `RAILS_ENV=test E2E_SERVER=1 bin/rails db:test:prepare`.

Left as in RSpec, so do not write tests that depend on them:

- Jobs are collected and never run (`:test` queue adapter). The file of a deleted or replaced image is therefore not purged and its old address still answers.
- CSRF protection is off.
- Uploads go to `tmp/storage`.

Parallel tests share the E2E database, and a reused server keeps its rows between runs. Give notes unique titles, do not assume an empty list, and delete what a test creates.
