# ADR 0006: Stimulus controllers inside contexts

Status: accepted

## Context

A context owns its UI (ADR 0004), including the few client-side behaviors of ADR 0002. Rails expects Stimulus controllers in `app/javascript/controllers`. We use importmap and Propshaft, with no JavaScript build.

## Decision

- A context's Stimulus controllers live in `app/contexts/<context>/ui/javascript/controllers/<context>/`. The context name is repeated as a directory on purpose: it is part of the asset path and of the module name, so two contexts cannot collide.
- `config/application.rb` adds each `app/contexts/*/ui/javascript` to the asset paths and to the importmap cache sweepers. This cannot move to `config/initializers/`, which runs after importmap has read its sweepers.
- `config/importmap.rb` pins each `ui/javascript/controllers` directory under `controllers`.
- Nothing is registered by hand. `eagerLoadControllersFrom("controllers", application)` turns the module `controllers/notes/image_preview_controller` into the identifier `notes--image-preview`.
- Only `ui/javascript/` is an asset path. Never add a directory that holds Ruby files, because assets are served to anyone.

## Consequences

- Identifiers carry the context prefix, which shows in templates where a behavior comes from.
- A new context with JavaScript needs a server restart, not a configuration change.
- All controllers are loaded on every page. Revisit if their number grows.
- There is no JavaScript test runner, so controller behavior is covered only by E2E tests of critical paths.
