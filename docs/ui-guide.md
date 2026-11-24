# UI guide

## Rules

1. **Tokens instead of ad hoc values.** Colors, spacing, fonts and radii are defined in `@theme` in `app/assets/tailwind/application.css`. No arbitrary values (`text-[13px]`, `bg-[#abc]`) without a justification.
2. **A component when an element repeats** or has logic (variants, states). Components live in `app/contexts/<context>/ui/components/` (context-specific) or `app/shared/ui/components/` (shared).
3. **Turbo before JS.** Turbo Drive/Frames/Streams first. Stimulus only for purely client-side behavior (toggle, focus, auto-submit).
4. **Semantic HTML and accessibility.** Real `button`/`a`/`label`, visible focus, contrast, keyboard navigation.
5. **Mobile first.** `sm:`/`md:` variants add to the base, they do not fix it.

## Turbo

- Every part of the page that updates independently has a `turbo_frame_tag` with a predictable id (`dom_id`).
- Form responses: success → Turbo Stream or redirect; failure → `422` with the form re-rendered.
- Broadcasts only for data shared between clients.

## Stimulus

One controller = one responsibility, `kebab-case` names, no business logic. Context controllers live in `app/contexts/<context>/ui/javascript/`, provided that path is added to the importmap (decided with the first feature).

## UI tests

- Components: ViewComponent specs (`render_inline`).
- Turbo interactions: request specs asserting the response (HTML/Turbo Stream).
- Critical paths: Playwright (`docs/testing.md`).

## To be filled in after the first feature

Palette, typography, layout and the base component library (button, form field, card, alert).
