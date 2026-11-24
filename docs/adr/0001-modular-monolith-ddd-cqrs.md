# ADR 0001: Modular monolith with DDD and CQRS

Status: accepted

## Context

The application should stay simple, but we want to practice DDD, CQRS and SOLID and to have a structure that AI agents can extend safely.

## Decision

- One deployable monolith split into contexts under `app/contexts/`.
- Layers: `domain`, `application` (commands and queries), `infrastructure`, `ui`.
- "Lite" CQRS: separate code paths, same database.
- Boundaries are enforced by Packwerk in CI.
- No frameworks such as Rails Event Store or dry-rb at the start. A simple command bus and event bus in `app/shared/`.

## Consequences

- More files and classes than the "Rails way"; in return, clear boundaries and testability.
- ActiveRecord models are an infrastructure detail, not the domain model.
- If the rules turn out too heavy for plain CRUD, we record the exception in a new ADR instead of quietly breaking the rule.
