# Proposal

## Why

Running the app locally needs rvm, nvm, Homebrew PostgreSQL 17 and several setup steps. A newcomer, or a machine without that toolchain, should be able to start the app with one command and see the notes page in a browser.

## What Changes

- Add a development `Dockerfile` (Ruby 3.4.13, matching `.ruby-version`) and a `.dockerignore`.
- Add `compose.yaml` with three services: `db` (PostgreSQL 17, named volume), `web` (Rails server on `0.0.0.0:3000`, published on the host) and `css` (Tailwind watcher).
- Prepare the database (create, migrate) automatically on first start through a container entrypoint.
- Keep uploaded ActiveStorage files and the database in named volumes so notes and images survive `docker compose down` and restarts.
- Give a way to run `bin/rspec` and `bin/ci` inside the container, separate from the GitLab and GitHub CI.
- Add a "Run with Docker" section to `README.md` and a `docs/docker.md` page.

## Capabilities

### New Capabilities
- `local-docker`: starting, using, persisting data of and running checks for the app in Docker on a developer machine.

### Modified Capabilities
<!-- None: the notes behavior does not change. -->

## Impact

- Bounded contexts: none touched. This is tooling around the whole app; no code under `app/` changes.
- New files at the repository root (`Dockerfile`, `compose.yaml`, `.dockerignore`, `bin/docker-entrypoint`), new `docs/docker.md`, edits to `README.md` and `AGENTS.md` (commands table).
- `config/database.yml` is expected to need no change: Rails merges a `DATABASE_URL` without a database name over it, as `.gitlab-ci.yml` already does.
- No new gems and no secrets in git.

## Out of scope

- A production image, Kamal, TLS, or any deployment.
- Running Playwright E2E inside Docker (it keeps running on the host, see `docs/testing.md`).
- Changes to `bin/ci`, `.gitlab-ci.yml` or `.github/workflows/ci.yml`.
- Dev Containers / IDE integration.
