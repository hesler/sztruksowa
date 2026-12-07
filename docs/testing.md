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

- Lives in `e2e/` (its own `package.json`; Node 22 via `nvm use`). Not part of `bin/ci` yet.
- First-time setup: `cd e2e && npm install && npm run install:browsers` (downloads Chromium).
- Run: `RAILS_ENV=test bin/rails db:prepare` once, then `cd e2e && npm test`. Playwright starts the Rails test server on port 3101 itself (see `e2e/playwright.config.ts`).
- Set up data with `bin/rails runner` or an endpoint available only in `test`, not through the UI. The `bin/rails runner` process cannot broadcast to the server's browsers, so seed before opening the page; a live-update test makes its change in a browser.
- In a live-update test, wait for `turbo-cable-stream-source[connected]` in the watching tab before making the change; a broadcast sent before the subscription is lost.
- Prefer role/label locators; no `sleep`, rely on auto-waiting and web-first assertions.
- The `e2e-writer` agent writes tests here; `e2e/tests/health.spec.ts` is the smoke test.

### How the E2E server differs from development

The server runs with `RAILS_ENV=test`. The Playwright config adjusts what would break a browser flow:

- Action Cable: `E2E_SERVER=1` selects the `async` adapter, so live updates reach other tabs. RSpec runs without it and keeps the `test` adapter. A server you start yourself on port 3101 is reused outside CI, so start it with the same variables.
- CSS: the server command runs `bin/rails tailwindcss:build` first.

Left as in RSpec, so do not write tests that depend on them:

- Jobs are collected and never run (`:test` queue adapter). The file of a deleted or replaced image is therefore not purged and its old address still answers.
- CSRF protection is off.
- Uploads go to `tmp/storage`.
- The database is the one RSpec uses, shared by parallel tests. Give notes unique titles, do not assume an empty list, and delete what a test creates. Rows left by a failed run can break RSpec; `bin/rails db:test:prepare` clears them.
