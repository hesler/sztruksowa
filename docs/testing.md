# Testing

## Kinds of tests

| What | Where | Notes |
|---|---|---|
| Domain | `spec/contexts/<context>/domain/` | No database, no Rails (`require "spec_helper"`), fastest |
| Handlers and queries | `spec/contexts/<context>/application/` | With the database, through repositories |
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

- Node 22 (`nvm use`), configuration in `e2e/`.
- Set up data with `bin/rails runner` or an endpoint available only in `test`, not through the UI.
- Test server on `RAILS_ENV=test` and a separate port.
- To be finalized while building the `e2e-writer` agent.
