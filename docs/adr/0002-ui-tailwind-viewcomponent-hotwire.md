# ADR 0002: UI with Tailwind, ViewComponent and Hotwire

Status: accepted

## Context

Views are ERB, interactions go through Turbo and Stimulus, and there is no Node at runtime. Agents need to produce a consistent interface.

## Decision

- Tailwind CSS v4 via `tailwindcss-rails` (standalone binary). Tokens (colors, spacing, typography) live in a single `@theme` block.
- ViewComponent for repeated UI elements. Plain partials where a component would be overkill.
- Turbo Frames/Streams are the default interaction mechanism. Stimulus only for small client-side behaviors.
- Detailed rules in `docs/ui-guide.md`.

## Consequences

- Utility classes in templates; consistency comes from components and tokens, not per-page stylesheets.
- Node is needed only for Playwright (E2E).
