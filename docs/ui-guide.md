# UI guide

## Rules

1. **Tokens instead of ad hoc values.** Colors, spacing, fonts and radii are defined in `@theme` in `app/assets/tailwind/application.css`. No arbitrary values (`text-[13px]`, `bg-[#abc]`) without a justification.
2. **A component when an element repeats** or has logic (variants, states). Components live in `app/contexts/<context>/ui/components/` (context-specific) or `app/shared/ui/components/` (shared).
3. **Turbo before JS.** Turbo Drive/Frames/Streams first. Stimulus only for purely client-side behavior (toggle, focus, auto-submit).
4. **Semantic HTML and accessibility.** Real `button`/`a`/`label`, visible focus, contrast, keyboard navigation.
5. **Mobile first.** `sm:`/`md:` variants add to the base, they do not fix it.

## Tokens

| Token | Example classes | Use |
|---|---|---|
| `--color-surface` | `bg-surface` | Page background |
| `--color-card` | `bg-card` | Cards, forms, controls |
| `--color-ink` | `text-ink` | Text |
| `--color-muted` | `text-muted` | Hints, secondary text |
| `--color-line` | `border-line` | Borders |
| `--color-accent` | `bg-accent`, `text-accent` | Primary actions, links, focus outline |
| `--color-accent-strong` | `hover:bg-accent-strong` | Hover of primary actions |
| `--color-on-accent` | `text-on-accent` | Text on the accent color |
| `--color-danger` | `text-danger`, `border-danger` | Errors, destructive actions |
| `--color-danger-soft` | `hover:bg-danger-soft` | Hover of destructive actions |
| `--spacing-gutter` | `px-gutter`, `space-y-gutter` | Page edges, gaps between cards and fields |
| `--spacing-card` | `p-card` | Padding inside a card |
| `--spacing-section` | `py-section`, `space-y-section` | Gaps between parts of a page |
| `--radius-control` | `rounded-control` | Buttons, inputs, images |
| `--radius-card` | `rounded-card` | Cards, forms |
| `--container-page` | `max-w-page` | Width of the page column |
| `--font-sans` | `font-sans` | The only typeface (system fonts) |

Tailwind's numeric spacing (`gap-2`, `py-2`) is fine for the small distances inside a control or a component.

## Typography

Page title `text-2xl font-semibold`, card title `text-lg font-semibold`, body text at the default size, labels `text-sm font-medium`, hints and errors `text-sm`. Text typed by a person gets `wrap-anywhere`, and `whitespace-pre-line` where line breaks matter.

## Layout

`app/views/layouts/application.html.erb` has a header and one centred column (`max-w-page`) with `space-y-section` between the parts of a page. Pages do not add their own container.

## Components

| Component | Use |
|---|---|
| `Shared::ButtonComponent` | Everything that looks like a button. `variant:` is `:primary`, `:secondary` or `:danger`. With `href:` it is a link, with `href:` and `method:` a one-button form, otherwise a `<button>` (`type: :submit` in forms) |
| `Shared::FormFieldComponent` | Label, control, hint and errors, with the ARIA attributes that tie them together. `as:` is the form builder method (`:text_field`, `:text_area`, `:file_field`) |
| `Notes::NoteCardComponent` | One note with its actions. The reference for a card |
| `Notes::NoteFormComponent` | The create and the edit form of a note |
| `Notes::NoteListComponent` | The list and its empty state |

A checkbox is written directly in the form; extract a component when a second one appears. There is no alert component yet.

A component gets read models or plain values, never an ActiveRecord object.

## Turbo

- Every part of the page that updates independently has a `turbo_frame_tag` with a predictable id. The component that fills a frame renders the frame too, so a stream can replace it whole.
- Naming follows `dom_id`, but read models are not ActiveModel objects, so components provide the ids: `new_note` (`Notes::NoteFormComponent::NEW_FRAME_ID`), `note_<id>` (`Notes::NoteCardComponent.frame_id`, holds the card or the edit form), `note_<id>_card` (`Notes::NoteCardComponent.card_id`, the card inside it), `notes` (`Notes::NoteListComponent::DOM_ID`, the list).
- Form responses: success → Turbo Stream, or a redirect for a request without Turbo; failure → `422` with the form re-rendered.
- A missing record → `404`. For a frame request, the response holds a frame with the requested id, or Turbo cannot show it.
- Empty states are always rendered inside their list and shown with `hidden only:block`, so streams need not manage them.
- Broadcasts only for data shared between clients. An event subscriber in `ui/` sends them (`Notes::BroadcastNoteChanges`).
- A broadcast must be safe in the tab that caused it. `prepend` is, because Turbo first removes the child with the same id.
- A broadcast must not destroy what another person is typing: an update replaces the card, not the frame that may hold a form.
- Broadcast HTML is rendered without a session. Its forms work because Turbo sends the CSRF token of the page.

## Stimulus

One controller = one responsibility, `kebab-case` names, no business logic. The server stays authoritative for every rule.

A context's controllers live in `app/contexts/<context>/ui/javascript/controllers/<context>/` and are loaded automatically. The identifier carries the context prefix: `controllers/notes/image_preview_controller.js` is `notes--image-preview` ([ADR 0006](adr/0006-context-stimulus-controllers.md)).

## UI tests

- Components: ViewComponent specs (`render_inline`, `type: :component`).
- Turbo interactions: request specs asserting the response (HTML/Turbo Stream).
- Broadcasts: specs reading `ActionCable.server.pubsub.broadcasts`.
- Critical paths: Playwright (`docs/testing.md`).
