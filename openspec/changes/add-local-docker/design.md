# Design

## Context

- Rails 8.1, Ruby 3.4.13 (`.ruby-version`), PostgreSQL 17, Tailwind v4 through `tailwindcss-rails` (CSS must be built; `bin/dev` runs `Procfile.dev` with `web` and `css` through foreman), importmap + Propshaft (no Node needed at runtime), ActiveStorage service `local` writing to `storage/`, Action Cable `async` in development.
- `config/database.yml`: development uses the database `sztruksowa_development`, test uses `sztruksowa_test` (or `sztruksowa_e2e` with `E2E_SERVER=1`). No host or credentials are set, so a `DATABASE_URL` without a database name (as in `.gitlab-ci.yml`) supplies them.
- The reference project `library_app` has a production-style Dockerfile and a compose file with `db` + `web`. Its ideas we take: PostgreSQL 17 with a named volume and a `pg_isready` healthcheck, `depends_on: service_healthy`, an entrypoint preparing the database, plain-HTTP local use. What we do not take: the production image, jemalloc, multi-stage build, demo `SECRET_KEY_BASE` (not needed in development).
- No Dockerfile exists in this repo yet.

## Goals / Non-Goals

**Goals:**
- `docker compose up` gives a working app at `http://localhost:3000` with live code reload.
- Notes and images persist across restarts.
- `bin/ci` runs in the container.

**Non-Goals:**
- Production image, deployment, E2E in Docker, Dev Containers (see proposal).

## Decisions

1. **Development environment, not test or production.** `RAILS_ENV=development` gives code reloading, Action Cable `async` (live note updates between tabs work) and ActiveStorage `local`. Production needs credentials and SSL settings; test disables CSRF and queues jobs without running them.
2. **One development image, source bind-mounted.** `Dockerfile` is a single stage on `ruby:3.4.13-slim` with `libpq-dev`, build tools, `libyaml-dev`, `curl` and `postgresql-client`; gems are installed at build time into `/usr/local/bundle`. Compose bind-mounts the repository at `/app` for reloading. Gems live in the image, so a `Gemfile` change needs `docker compose build`. Alternative considered: a named bundle volume, rejected as it hides stale-gem problems.
3. **Services.** `db` (`postgres:17`, volume `postgres_data`, healthcheck), `web` (`bin/rails server -b 0.0.0.0`, port `3000:3000`, depends on `db` healthy), `css` (`bin/rails tailwindcss:watch`, same image and mount). `web` waits for the first CSS build via a small step in the entrypoint (`tailwindcss:build` once) so the page is styled on first load; `css` then keeps it fresh. `web` and `css` share one image (`sztruksowa-dev`) and `css` sets `stdin_open: true`, because Tailwind v4 watch exits when stdin closes. Compose publishes `${PORT:-3000}` on the host side only; the container always listens on 3000. Alternative: foreman through `bin/dev` in one container, rejected because compose already supervises processes and gives per-service logs.
4. **Database from env.** Compose sets `DATABASE_URL=postgres://sztruksowa:sztruksowa@db:5432` (no database name, so `config/database.yml` names the database per environment). No change to `database.yml`. The credentials are local-only and live in `compose.yaml`; the published db port is not exposed to the host.
5. **Entrypoint `bin/docker-entrypoint`.** For the `web` command it runs `bin/rails db:prepare` (create, load schema or migrate) and removes a stale `tmp/pids/server.pid`; other commands (such as `bin/ci`) pass through untouched. `bin/rails db:prepare` is idempotent, so later starts only apply new migrations.
6. **Persistence.** `postgres_data` for the database and `storage_data` mounted at `/app/storage` (overlays the bind mount) for ActiveStorage files. `log` and `tmp` stay in the bind mount.
7. **Running checks.** `docker compose run --rm -e RAILS_ENV=test web bin/ci` (and `bin/rspec`). With `RAILS_ENV=test` Rails uses `sztruksowa_test`, so development data is untouched. The entrypoint prepares the database only for the server command; `bin/ci`'s own `db:test:prepare`-style setup in RSpec (`maintain_test_schema`) loads the schema. Verified during implementation; if it does not, the docs show `bin/rails db:test:prepare` first. `bin/ci`, `.gitlab-ci.yml` and `.github/workflows/ci.yml` are not edited.
8. **Host access.** Rails development allows `localhost` and IP hosts by default, so `http://localhost:3000` works without `config.hosts` changes. Verified during implementation.
9. **`.dockerignore`** excludes `.git`, `.env*`, `config/master.key`, `log/*`, `tmp/*`, `storage/*`, `node_modules`, `e2e/node_modules`, `e2e/test-results`, `e2e/playwright-report`, `.claude`, `.idea`.
10. **Docs.** `README.md` gets a short "Run with Docker" section; `docs/docker.md` has details (commands, persistence, reset, checks, troubleshooting); `AGENTS.md` commands table gets one line.

## Risks / Trade-offs

- Bind mounts on macOS are slower than native files; acceptable for local use.
- Files created in the container by root could be owned by root on Linux hosts; the image runs as a non-root user with uid 1000 to limit this, and the docs mention `docker compose run --user`.
- `storage_data` hides the host's `storage/` directory in the container, so existing host uploads do not appear in Docker; Docker keeps its own data.
- Port 3000 may be taken (for example by `bin/dev`); the docs show `PORT=3001 docker compose up`, with the host port taken from that variable.
- The `.:/app` bind mount exposes `config/master.key` and `.env*` inside the container at runtime; `.dockerignore` only protects the image build. The stack runs in development and does not need them, and the port is published on `127.0.0.1` only.
