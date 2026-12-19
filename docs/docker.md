# Running with Docker

Docker runs the app, PostgreSQL 17 and the Tailwind watcher, so you need neither Ruby, Node nor PostgreSQL on the host. The stack is for local development only (`RAILS_ENV=development`, code reloading on). Files: [`Dockerfile`](../Dockerfile), [`compose.yaml`](../compose.yaml), [`bin/docker-entrypoint`](../bin/docker-entrypoint).

## Start and stop

```bash
docker compose up
```

The first start builds the image, creates and migrates the database and builds the stylesheet. Then open <http://localhost:3000>. Later starts only apply pending migrations. Stop with `Ctrl+C`, or run detached:

```bash
docker compose up -d
```

```bash
docker compose down
```

## Logs

```bash
docker compose logs -f web
```

Services: `web` (Rails server), `css` (Tailwind watch), `db` (PostgreSQL).

## Rebuild after a Gemfile change

Gems are installed in the image, not in the bind mount, so after changing `Gemfile` or `Gemfile.lock`:

```bash
docker compose up --build
```

## Change the port

The container always listens on 3000; `PORT` changes the host side. The port is published on `127.0.0.1` only.

```bash
PORT=3001 docker compose up
```

## Run the checks

The checks run against the test database `sztruksowa_test` in the same PostgreSQL container, created on the first run. Development data is not touched.

```bash
docker compose run --rm -e RAILS_ENV=test web bin/ci
```

```bash
docker compose run --rm -e RAILS_ENV=test web bin/rspec
```

The stack does not need to be running; `db` is started and waited for automatically. End-to-end tests (Playwright) are not part of the Docker setup.

## Persistence and reset

Two named volumes keep data between restarts: `postgres_data` (database) and `storage_data` (uploaded images, mounted at `/app/storage`). `docker compose down` keeps them. To start from scratch:

```bash
docker compose down --volumes
```

Docker has its own data: notes and uploads of a host `bin/dev` setup do not appear in the containers, and the other way round.

## Troubleshooting

- **Port 3000 is taken** (for example by `bin/dev`): stop it or use `PORT=3001 docker compose up`.
- **Root-owned files on Linux:** the image runs as uid 1000. If your host user has another uid, files created in the container (`log/`, `tmp/`) may not match; run with `docker compose run --user "$(id -u):$(id -g)" ...` or fix with `sudo chown -R "$USER" log tmp`.
- **The bind mount exposes secrets:** `.:/app` makes `config/master.key` and `.env*` visible inside the container (`.dockerignore` only protects the image build). The development stack does not need them and the port is bound to `127.0.0.1`, but do not publish the image or widen the port binding.
- **A `FATAL` line from `db` on the first start:** the health probe can connect while PostgreSQL is still initializing, and PostgreSQL logs the refused connection. It is harmless (it did not appear in every run); `web` starts only after the `db` health check passes.
- **Stale styles or gems:** rebuild with `docker compose up --build`; as a last resort reset with `docker compose down --volumes`.
