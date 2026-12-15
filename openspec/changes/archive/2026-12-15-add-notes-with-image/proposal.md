# Proposal

## Why

The delivery pipeline (OpenSpec → implementer → parallel reviewers → local test → PR) has never run on real code, and the architecture rules (DDD, CQRS, Hotwire, ViewComponent, ActiveStorage) exist only on paper. A small, neutral feature exercises every layer once and fixes the reference patterns that all later features and agents will copy.

## What Changes

- Add a neutral `notes` bounded context: a person can create, view, edit and delete notes (title and body) and optionally attach one image to a note.
- The notes list is the home page. Creating, editing and deleting happen in place with Turbo Frames and Turbo Streams; other open browser tabs see changes without a reload.
- Establish reusable foundations in `app/shared/`: command bus, query bus, event bus and a result type.
- Establish the layout for a context: layer directories, how controllers, views, ViewComponents and Stimulus controllers are loaded from inside a context, and the wiring: a registration unit per context that connects its handlers to repositories and the buses, and the composition root that calls these units.
- Record these decisions as ADRs 0004-0006 and fill in the reference parts of `docs/ui-guide.md`.
- Add Playwright E2E tests for the notes paths that need a browser: creating a note with an image, editing and deleting it; another open tab following those changes; cancelling an edit; the image preview and the warning for a file over 5 MB.

## Capabilities

### New Capabilities

- `notes`: create, list, view, edit and delete notes, with validation and live updates across tabs.
- `note-images`: attach, replace and remove a single image on a note, with type and size validation.

### Modified Capabilities

None. There are no existing specs.

## Impact

- **Bounded context:** `notes` (new). Shared kernel additions in `app/shared/` (buses, result, base error).
- **Code:** `app/contexts/notes/**`, `app/shared/**`, `config/initializers` (composition root, importmap and asset paths for contexts), `config/routes.rb`, database migration for `notes`, ActiveStorage tables (already installed), `e2e/tests/`.
- **Dependencies:** none new. Image variants (which need libvips) are not used.
- **Docs:** ADRs 0004-0006, `docs/architecture/README.md` (updated layout), `docs/ui-guide.md`.

## Out of Scope

- Authentication, authorization and multiple users (the app is single anonymous user for now).
- Pagination, search, sorting options, tags, rich text, multiple images per note, image variants or thumbnails, drag-and-drop upload.
- Deployment, background cleanup of orphaned blobs beyond ActiveStorage defaults.
