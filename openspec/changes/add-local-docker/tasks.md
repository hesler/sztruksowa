# Tasks

## 1. Docker stack that serves the app

Goal: `docker compose up` shows the notes page at `http://localhost:3000`, and notes with images survive a restart. Estimated size: about 150 lines.

- [x] 1.1 Add `.dockerignore` (excluding secrets, `.git`, logs, `tmp`, `storage`, E2E artifacts, `node_modules`)
- [x] 1.2 Add `Dockerfile` (Ruby 3.4.13 slim, build deps, gems installed, non-root user)
- [x] 1.3 Add `bin/docker-entrypoint` (remove stale pid, `db:prepare` for the server command, pass other commands through)
- [x] 1.4 Add `compose.yaml` with `db` (PostgreSQL 17, named volume, healthcheck), `web` (0.0.0.0:3000, `PORT` override, `storage_data` volume) and `css` (Tailwind watch); build the CSS once before the server starts
- [x] 1.5 Verify by hand: clean `docker compose up`, notes page loads styled, create a note with an image, `docker compose down` and `up`, note and image are still there; `docker compose down --volumes` resets
- [x] 1.6 Confirm `bin/ci` on the host still passes and CI files are untouched

## 2. Checks in the container and documentation

Goal: the checks run inside the container and a developer can learn the setup from the docs. Estimated size: about 120 lines.

- [ ] 2.1 Verify and document `docker compose run --rm -e RAILS_ENV=test web bin/ci` and `bin/rspec`; adjust the entrypoint or compose if the test database is not prepared
- [ ] 2.2 Add `docs/docker.md` (start, stop, logs, rebuild, reset, change port, checks, persistence, troubleshooting)
- [ ] 2.3 Add a "Run with Docker" section to `README.md` and a line to the `AGENTS.md` commands table; add a changelog entry in `README.md`
- [ ] 2.4 Final check: `bin/ci` passes on the host and the Docker check passes in the container
