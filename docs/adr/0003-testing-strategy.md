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

## Addendum (2026-12-07): first E2E tests

### Correction to the pyramid

"Handler and query tests with the database" above is wrong about command handlers. Command handlers are tested against in-memory implementations of their ports, without persisting to the database. Of the handler, query and repository tests, only those of repositories and query handlers use the database. Request specs and other tests of the wired application are not affected by this correction.

### What the first E2E tests cover

Besides the `/up` smoke test, `e2e/tests/notes.spec.ts` covers the notes paths that need a browser:

- creating a note with an image, editing it and deleting it;
- another open tab following a note being created, edited and deleted;
- cancelling an edit;
- the preview of a chosen image and the warning for a file over 5 MB.

Cancelling an edit and the image preview with its 5 MB warning count as paths worth an E2E test because these tests are the only automated coverage of that client-side behaviour.

### How the E2E server differs

Playwright starts its own server with `RAILS_ENV=test` and `E2E_SERVER=1` on port 3101. Unlike RSpec, it uses the database `sztruksowa_e2e` and the `async` Action Cable adapter. Playwright prepares that database and builds the CSS before starting the server. Jobs are still not run, CSRF protection is still off and uploads still go to `tmp/storage`.

### Test data

Data a test needs beforehand is seeded and cleaned up with `bin/rails runner`, not through the UI. The UI creates a note only when creating it is the behavior under test.

E2E tests stay outside `bin/ci`. Setup, commands and writing rules are in `docs/testing.md`.
