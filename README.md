# Sztruksowa

A Rails application built as a modular monolith with DDD, CQRS and SOLID, developed together with AI agents from written specifications. It runs locally only.

**Status:** early stage. The first feature, a small `notes` pilot that exercises every layer once, is in place: notes with an optional image can be created, edited and deleted, and open lists update live. Its specification is kept in [`openspec/`](openspec/), and Playwright tests cover its browser paths.

## Stack

- Ruby 3.4, Rails 8.1, PostgreSQL 17
- Hotwire (Turbo and Stimulus), importmap, Propshaft
- Tailwind CSS v4, ViewComponent
- Active Storage (local disk)
- RSpec, FactoryBot, Playwright
- Packwerk, RuboCop, Brakeman, bundler-audit

## How the project is built

### Spec first

Behavior is described with [OpenSpec](openspec/) before any code is written. The default flow for a feature:

1. **Propose:** a change with a proposal, specs, design and tasks (`openspec-propose`).
2. **Implement:** task by task, test-first.
3. **Verify:** `bin/ci` must pass.
4. **Review:** read-only agents check consistency, security, architecture and performance.
5. **Merge request:** opened on GitLab (GitHub on request) and merged only after green CI and an explicit decision by the author.

The `/deliver <change> [subtask]` command in Claude Code orchestrates steps 2-5 for one subtask (a `## N.` group of `tasks.md`) of an already proposed change; each subtask is its own merge request, merged before the next one starts. See [the command](.claude/commands/deliver.md) and the [agent definitions](.claude/agents/).

### Architecture

Each bounded context lives in `app/contexts/<context>/`, shared code in `app/shared/`.

```
ui  -->  application  -->  domain  <--  infrastructure
```

- `domain` holds the business rules and knows nothing about Rails or Active Record.
- `application` holds commands (change state) and queries (read only).
- Contexts talk through their public API or domain events. Packwerk enforces the declared dependencies between packages, and an architecture spec enforces the `public/` API and the layer rules.

## Running it locally

### Requirements

- Ruby from [`.ruby-version`](.ruby-version) (via RVM)
- PostgreSQL 17 on port 5432 (for example from Homebrew)
- Node from [`.nvmrc`](.nvmrc) (via nvm), needed for end-to-end tests

### Setup and start

Select the right Ruby:

```bash
rvm use
```

Install gems, prepare the database and start the server:

```bash
bin/setup
```

Later, starting the server (Rails and the Tailwind watcher) is enough:

```bash
bin/dev
```

The app listens on <http://localhost:3000>. The home page is the list of notes; `/up` is the health check.

### Run with Docker

Docker alone is enough (no Ruby, Node or PostgreSQL on the host):

```bash
docker compose up
```

The app listens on <http://localhost:3000>. Details, checks in the container and troubleshooting: [docs/docker.md](docs/docker.md).

### Checks and tests

| What | Command |
|---|---|
| All checks (same as CI) | `bin/ci` |
| Tests | `bin/rspec` |
| Style, with autocorrect | `bin/rubocop -a` |
| Context boundaries | `bin/packwerk check` |
| Security | `bin/brakeman`, `bin/bundler-audit`, `bin/importmap audit` |

End-to-end tests are not part of `bin/ci` yet. First-time setup:

```bash
nvm use
```

```bash
(cd e2e && npm install && npm run install:browsers)
```

Run them (PostgreSQL must be running; the run prepares its own `sztruksowa_e2e` database):

```bash
(cd e2e && npm test)
```

## Documentation

| Document | Content |
|---|---|
| [AGENTS.md](AGENTS.md) | Rules for AI agents working in the repository |
| [Architecture](docs/architecture/README.md) | Layers, CQRS, communication between contexts |
| [Decision records](docs/adr/) | Why the rules are what they are |
| [UI guide](docs/ui-guide.md) | Design tokens and component rules |
| [Testing](docs/testing.md) | Test types and conventions |
| [Docker](docs/docker.md) | Running the app and the checks in containers |

## Changelog

Notable changes, newest first. Add an entry in the pull request that makes the change.

### Unreleased

- Docker: `docker compose up` runs the app, PostgreSQL 17 and the Tailwind watcher at <http://localhost:3000>, with notes and images kept in named volumes; `bin/ci` runs in the container. See [docs/docker.md](docs/docker.md).
- Notes: create, edit and delete short notes with an optional image (JPEG, PNG, WebP or GIF, up to 5 MB), listed on the home page and updated live in open tabs. Active Storage direct uploads are turned off.
- End-to-end tests for notes (Playwright), run against their own database, `sztruksowa_e2e`. The run stops if `DATABASE_URL` points it at another database.
- Context foundations: autoloading and view paths for `app/contexts/`, command, query and event buses, per-context registration, and an architecture spec for the layer rules.
- Decision records: context layout ([ADR 0004](docs/adr/0004-context-layout-and-autoloading.md)), buses and composition root ([ADR 0005](docs/adr/0005-buses-result-and-composition-root.md)), Stimulus controllers in contexts ([ADR 0006](docs/adr/0006-context-stimulus-controllers.md)).
- Delivery through GitLab merge requests by default (`glab`), with a GitLab CI pipeline running `bin/ci`.
- Security: `websocket-driver` updated to 0.9.2.
- README describing the project, the way of working, local setup and this changelog.

### 2026-11-30

- OpenSpec setup and project-scoped skill plugins ([#4](https://github.com/hesler/sztruksowa/pull/4)).
- Delivery agents and the `/deliver` command ([#5](https://github.com/hesler/sztruksowa/pull/5)).
- Pull request template, label docs and Playwright E2E scaffold ([#6](https://github.com/hesler/sztruksowa/pull/6)).

### 2026-11-24

- Rails 8.1 skeleton with Hotwire, Tailwind, RSpec, Packwerk and CI ([#1](https://github.com/hesler/sztruksowa/pull/1)).
- Agent guidelines, architecture docs and decision records ([#3](https://github.com/hesler/sztruksowa/pull/3)).

## License

[MIT](LICENSE)
