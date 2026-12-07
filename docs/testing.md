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
- Set up data with `bin/rails runner` or an endpoint available only in `test`, not through the UI.
- Prefer role/label locators; no `sleep`, rely on auto-waiting and web-first assertions.
- The `e2e-writer` agent writes tests here; `e2e/tests/health.spec.ts` is the smoke test.
