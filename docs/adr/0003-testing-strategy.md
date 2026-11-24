# ADR 0003: Testing strategy

Status: accepted

## Decision

- RSpec + FactoryBot. TDD: a failing test before the code.
- Pyramid: many fast unit tests of `domain` (no database), handler and query tests with the database, a few request/component tests, very few E2E tests.
- E2E in Playwright (Node 22) in the `e2e/` directory, only for critical paths. Run separately from `bin/ci` until they are stable.
- Capybara and Rails system tests are not used.

## Consequences

- `domain` can be tested without Rails, so the tests are fast.
- Detailed rules in `docs/testing.md`.
