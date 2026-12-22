# AGENTS.md

Sztruksowa is a Rails application (modular monolith) built with DDD + CQRS + SOLID. This file is the instruction set for every AI agent working in this repo. Keep it short; details live in `docs/`.

## Language

Everything in this repository is written in English: code, comments, docs, specs, skills, agent definitions, commit messages, PR titles and descriptions. The user chats with agents in Polish, but nothing Polish goes into the repo.

## Stack

Ruby 3.4 / Rails 8.1, PostgreSQL, Hotwire (Turbo + Stimulus), importmap, Propshaft, Tailwind CSS v4, ViewComponent, ActiveStorage (local disk), RSpec + FactoryBot, Playwright (E2E), Packwerk. The app runs locally only.

## Environment

- Before working: `rvm use` and `nvm use` (the shell defaults are different versions).
- Use `bin/rails`, `bin/rspec`, `bin/rubocop` (the `rails` alias does not work in scripts).
- Server: `bin/dev`. Database: PostgreSQL 17 from Homebrew on port 5432.

## Commands

| What | Command |
|---|---|
| All checks (same as CI) | `bin/ci` |
| Tests | `bin/rspec` / `bin/rspec spec/path_spec.rb:LINE` |
| Style | `bin/rubocop -a` |
| Context boundaries | `bin/packwerk check` |
| Security | `bin/brakeman`, `bin/bundler-audit`, `bin/importmap audit` |
| Docker (app and checks) | `docker compose up`; details in `docs/docker.md` |

A task is done only when `bin/ci` passes.

## Architecture (summary; full version: `docs/architecture/README.md`)

- Domain code lives in `app/contexts/<context>/`, shared code in `app/shared/`.
- Layers inside a context: `domain/` (rules, no ActiveRecord), `application/commands|queries/`, `infrastructure/` (AR models, repositories), `ui/` (controllers, ERB views, components).
- Dependencies: `ui` → `application` → `domain`; `infrastructure` implements ports defined in `domain`/`application`. `domain` knows nothing about Rails or AR.
- A command changes state and returns only a result; a query reads and has no side effects.
- Contexts talk to each other through their public API (`app/contexts/<context>/public/`) or domain events, never through another context's AR models. Packwerk enforces the declared dependencies between packages; `spec/architecture/layers_spec.rb` enforces the `public/` API and the layer rules.
- Controllers are thin: parse params, call a command or query, choose the response (Turbo Stream or HTML).
- Architectural decisions live in `docs/adr/`. To change a rule, write a new ADR.

## UI

Tailwind + ViewComponent + Turbo; Stimulus only for small client-side behaviors. Rules and tokens: `docs/ui-guide.md`. Do not add ad hoc colors or sizes; use the tokens from `@theme`.

## Testing

TDD: failing test first, then code. Rules: `docs/testing.md`. E2E tests (Playwright) only for critical user paths, in `e2e/` (setup and commands in `docs/testing.md`).

## Skills

Project-scoped plugins are declared in `.claude/settings.json`: `superpowers` (brainstorming, writing-plans, test-driven-development, systematic-debugging, verification-before-completion, requesting/receiving-code-review, subagent-driven-development) and `mattpocock-skills` (tdd, domain-modeling, grilling, handoff, ...). OpenSpec skills (`openspec-propose`, `openspec-apply-change`, `openspec-archive-change`, `openspec-explore`) live in `.agents/skills/` and `.claude/skills/`.

Default flow for a feature: `openspec-propose` (spec, design, tasks) → per task: `writing-plans` + `test-driven-development` → `verification-before-completion` → review agents → PR.

## Agents

Defined in `.claude/agents/`. `/deliver <change>` (`.claude/commands/deliver.md`) orchestrates them.

| Agent | Role | Edits code |
|---|---|---|
| `implementer` | Implements OpenSpec tasks and fix lists, test-first | yes |
| `review-consistency`, `review-security`, `review-architecture`, `review-performance` | Read-only review of the diff, run in parallel | no |
| `e2e-writer` | Playwright tests in `e2e/` for critical paths | only `e2e/` |
| `pr-babysitter` | Reads CI, conflicts and comments via `glab` (`gh` for GitHub), judges merge readiness, produces a fix list | no |
| `local-tester` | Runs the app locally and checks scenarios with `curl` and logs | no |

Subagents cannot spawn subagents, so orchestration stays in the main session.

## Remotes

| Remote | Host | CLI | Use |
|---|---|---|---|
| `gl_origin` | GitLab, `hesler/sztruksowa` | `glab` | Default: push, merge requests, CI (`.gitlab-ci.yml`), base branch `gl_origin/main` |
| `origin` | GitHub, `hesler/sztruksowa` | `gh` | Only when the user asks for GitHub: pull requests, CI (`.github/workflows/ci.yml`), base branch `origin/main` |

Pass `-R hesler/sztruksowa` to `glab`, because the repository has two remotes. "PR" in these instructions means a merge request on GitLab. The two `main` branches are not synced automatically.

## Workflow

- System behavior is described by OpenSpec (`openspec/`). Do not implement a feature without a change/spec; the spec is the source of truth and `tasks.md` is the list of steps.
- Work on a branch, never directly on `main`. Small, focused PRs: a change is delivered as subtasks (the `## N.` groups of `tasks.md`), one merge request per subtask, merged one after another from a fresh `main`. Aim for about 400 changed lines or fewer per subtask, not counting specs, generated files and lockfiles.
- Merge only after green CI and only on an explicit instruction from the user.
- Never commit secrets (`config/master.key`, `.env`).

## Do not

- Bypass Packwerk (`# packwerk:ignore`, `todo`) without the user's approval.
- Disable RuboCop/Brakeman rules to get code through.
- Add gems without a justification in the PR.
- Call `ActiveRecord` from `domain/` or from views.
