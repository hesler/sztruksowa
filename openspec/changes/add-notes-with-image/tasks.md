# Tasks

Each task is delivered test-first and leaves `bin/ci` green.

## 1. Context foundations

- [x] 1.1 Configure the context layer directories as Zeitwerk roots (design D1), the context view paths and the `app/shared` namespace in `config/initializers/contexts.rb`; verify with a spec that autoloads a throwaway constant from a layer directory (remove the fixture afterwards) and `bin/rails zeitwerk:check` passes
- [x] 1.2 Add `Shared::Result`, `Shared::DomainError` and specs covering success, failure with an errors hash, and unwrapping; verify the specs pass
- [x] 1.3 Add `Shared::CommandBus` and `Shared::QueryBus` with a registry that raises on missing or duplicate handlers, plus `Shared::Buses` accessors resettable in tests; verify with specs for dispatch, missing handler and duplicate handler
- [x] 1.4 Add `Shared::EventBus` over `ActiveSupport::Notifications` (`publish`, `subscribe`) and verify with specs for delivery, multiple subscribers and unsubscribe in test teardown
- [x] 1.5 Create the `notes` package (`app/contexts/notes/package.yml`, `public/`) and a root dependency on `app/shared`; verify `bin/packwerk validate` and `bin/packwerk check` pass
- [x] 1.6 Write ADR 0004 (context layout and autoloading) and ADR 0005 (buses, result, composition root) and link both in `docs/adr/README.md`; update the layout section of `docs/architecture/README.md`; verify links resolve

## 2. Domain

- [x] 2.1 Add value object `Notes::ImageAttachment` with allowed types (JPEG, PNG, WebP, GIF) and the 5 MB inclusive limit; verify unit specs (no Rails, `require "spec_helper"`) for each type, an unsupported type, 5 MB accepted and 5 MB + 1 byte rejected
- [x] 2.2 Add aggregate `Notes::Note` with `create`, `revise`, `attach_image`, `remove_image`, title stripping and the 120/10000 limits, raising `Notes::InvalidNote` with an errors hash; verify unit specs for blank title, 120 vs 121 characters, whitespace stripping, long body and image replacement
- [x] 2.3 Add domain events `NoteCreated`, `NoteUpdated`, `NoteDeleted`, the `Notes::NoteNotFound` error and the `Notes::NoteRepository` port documented as a duck type; verify with a shared RSpec contract example (`it_behaves_like "a note repository"`) exercised against an in-memory implementation used by later handler specs
- [x] 2.4 Add the architecture spec (`spec/architecture/layers_spec.rb`) forbidding framework constants per layer (design D6), dependencies against the layer direction, and references from outside a context to anything but its `public/` constants (composition root and routes excepted); verify it passes and that a deliberately added forbidden reference makes it fail (then remove it)

## 3. Application and persistence

- [x] 3.1 Add migration creating `notes` (`title` not null, `body` not null default `""`, timestamps, index on `created_at`), AR model `Notes::NoteRecord` with `has_one_attached :image`, and `Notes::ActiveRecordNoteRepository`; verify the shared repository contract examples pass against it, including a transactional failure leaving the old image in place
- [x] 3.2 Add `Notes::ImageUpload` and the commands `CreateNote`, `UpdateNote`, `DeleteNote` with handlers that map `InvalidNote` to `Result.failure`, persist through the port and publish events; verify handler specs using the in-memory repository (valid, invalid, not found, image replace and remove, events published once)
- [x] 3.3 Add queries `ListNotes` and `GetNote`, read models `NoteSummary` and `NoteDetail`, and infrastructure query handlers that preload the image attachment; verify specs for newest-first ordering, not found, and a query-count assertion proving no N+1 for 10 notes with images
- [x] 3.4 Add the composition root in `config/initializers/contexts.rb` and the `Notes::Registration` unit it calls to register handlers on the buses and the event subscribers; verify with a request-level smoke spec that `Shared::Buses.command` can create a note end to end through the real repository

## 4. UI

- [x] 4.1 Add shared `Shared::ButtonComponent` and `Shared::FormFieldComponent`, introduce the design tokens in `@theme` (colors, spacing, radius, font) and the base layout; verify ViewComponent specs with `render_inline` and `bin/rails tailwindcss:build` succeeds
- [x] 4.2 Add `Notes::NoteCardComponent` and `Notes::NoteFormComponent` (including the image field and a remove-image checkbox on edit); verify component specs for card with and without image, form with errors, and the empty state
- [x] 4.3 Add routes, `Notes::NotesController` and views (index with empty state, new, edit, Turbo Stream responses for create, update and destroy, `422` on invalid input, not-found handling); verify request specs for HTML and Turbo Stream responses, validation failures, unsupported file type, oversized file, renamed text file and missing note
- [x] 4.4 Add Stimulus controller `notes--image-preview`, the importmap pin and asset path for context JavaScript, and write ADR 0006; verify the importmap resolves the controller (`bin/importmap json` lists it) and the page renders the controller attribute in a request spec
- [x] 4.5 Add `Notes::BroadcastNoteChanges` subscriber and `turbo_stream_from "notes"` on the index page; verify specs asserting the broadcast streams (prepend, replace, remove) and that the creating response does not produce a duplicate card
- [x] 4.6 Update `docs/ui-guide.md` with the real tokens, component list, Turbo frame naming and the Stimulus loading convention; verify every referenced path and class name exists

- [x] 4.7 Shadow Active Storage's direct upload endpoint so it answers `404`; verify with a request spec that no blob is created

## 5. End-to-end and finish

- [x] 5.1 After the user approves downloading Chromium (`cd e2e && npm run install:browsers`), add the Playwright test "create a note with an image, edit it, delete it" and a two-tab live-update test; verify `cd e2e && npm test` passes against the test server
- [x] 5.2 Add an addendum to ADR 0003 about the first E2E tests and seed no data in the UI; verify `docs/adr/README.md` is consistent
- [x] 5.3 Run `bin/ci`, the local manual check with `local-tester` against every scenario in both specs, and the four review agents; verify all pass or findings are resolved

## Workflow follow-up

- Archive the change with `openspec-archive-change` after the PR is merged, then verify `openspec/specs/notes/spec.md` and `openspec/specs/note-images/spec.md` exist.
