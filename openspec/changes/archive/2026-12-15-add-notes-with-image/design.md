# Design

## Context

See proposal.md for motivation. Today the app is a bare Rails 8.1 skeleton: `app/contexts/` and `app/shared/` are empty Zeitwerk roots, Packwerk has only the root package, ActiveStorage is installed (local disk), and ViewComponent, Tailwind, importmap and Stimulus are available. ADR 0001-0003 fix the principles (modular monolith, DDD/CQRS-lite, Tailwind + ViewComponent + Turbo, test pyramid). They deliberately leave open how a context is laid out for Rails autoloading, how views and Stimulus controllers are found, and how handlers are wired. This change decides those with a real feature.

## Goals / Non-Goals

**Goals:**
- Implement the `notes` and `note-images` specs end to end across all four layers.
- Produce reusable, minimal shared kernel pieces (buses, result, error) and a repeatable context layout.
- Make the layer rules checkable by a spec and Packwerk, not only by review.

**Non-Goals:**
- A general-purpose messaging framework (no async buses, no outbox, no event store).
- Authentication, pagination, image variants (see proposal Out of Scope).
- Designing a full component library; only the components this feature needs.

## Decisions

### D1. Context layout and autoloading (new ADR 0004)

```
app/contexts/notes/
  package.yml
  registration.rb               # wires the context to the buses (D2)
  public/                       # what other contexts may call (empty for now, .keep only)
  domain/                       # note.rb, note_repository.rb (port), image_attachment.rb, events/
  application/                  # commands/, queries/, read_models/, event handlers
  infrastructure/               # note_record.rb (AR), active_record_note_repository.rb, query handlers
  ui/
    controllers/ components/ views/ javascript/controllers/notes/
```

Each layer directory is a Zeitwerk root directory with the context as its namespace, so constants stay short: `Notes::Note`, `Notes::Commands::CreateNote`, `Notes::NotesController`, `Notes::NoteCardComponent`. The list is configured once in `config/initializers/contexts.rb`: `public`, `domain`, `domain/events`, `application`, `application/read_models`, `infrastructure`, `ui`, `ui/controllers`, `ui/components`. Views live in `ui/views/` (added to the view paths), so the notes controller renders `notes/notes/index`. Shared UI components live in `app/shared/ui/components/` as `Shared::...`.

Zeitwerk `collapse` was the first choice and was rejected during implementation: Packwerk builds its constant map from the root directories, so it silently ignores references to constants in collapsed directories.

Alternative considered: keep layer namespaces (`Notes::Domain::Note`). Rejected: long constants everywhere for little gain, since layer rules are enforced by checks (D6), not by names.

Consequence: names are unique per context across layers; a `Notes::Note` aggregate and a `Notes::NoteRecord` AR model must not clash, hence the `Record` suffix for AR models.

### D2. Command, query and event buses (new ADR 0005)

- `Shared::Result` (`Success(value)`, `Failure(errors)`) is what commands return. Errors are a hash `{ attribute => [messages] }` usable directly by forms.
- `Shared::CommandBus#call(command)` and `Shared::QueryBus#call(query)` look up one handler per command or query class in a registry and raise if none or several are registered. Commands and queries are immutable `Data.define` objects. Handlers are plain objects with `call(message)` and keyword-injected collaborators.
- `Shared::EventBus` wraps `ActiveSupport::Notifications`: `publish(event)` and `subscribe(EventClass) { |event| ... }`, synchronous and in-process. Events are `Data.define` objects in `domain/events/` (`Notes::NoteCreated`, `Notes::NoteUpdated`, `Notes::NoteDeleted`). Handlers publish events after a successful save, never from AR callbacks.
- `Shared::Buses` also holds the event bus; it is reset before a code reload so subscribers are not duplicated.
- Each context has a registration unit (`Notes::Registration.register(commands:, queries:, events:)`) that builds its repositories and handlers, registers them and subscribes the context to its own events; it is the only place in the context that knows infrastructure classes together with application classes.
- Composition root: `config/initializers/contexts.rb` (inside `Rails.application.config.to_prepare`) calls the registration units with the application's buses. Subscriptions across contexts are wired only here, handing the event to the subscribing context's command; contexts never name another context's domain events. Controllers receive the buses through `Shared::Buses` (module-level accessors), which tests can reset.

Alternatives considered: a DI container gem or dry-rb (rejected, ADR 0001: no frameworks yet); calling handlers directly from controllers without a bus (rejected: no seam for logging, transactions or later async handling, and weaker pattern for agents to copy).

### D3. Domain model

- Aggregate `Notes::Note` with `id` (assigned by the repository on first save), `title`, `body`, `image` (optional `Notes::ImageAttachment`), `created_at`. Factory `Note.create(title:, body:, image:)` and behaviors `revise(title:, body:)`, `attach_image`, `remove_image` enforce the invariants (`revise` changes both texts at once, so an edit reports every problem, as creating does; `Note.restore` rebuilds a stored note for repositories, and `new` is private): title stripped, 1-120 chars; body at most 10000 chars. Before the limits apply, creating and revising drop NUL bytes (PostgreSQL rejects them) and turn CRLF line breaks into LF. Violations raise `Notes::InvalidNote` carrying an errors hash; handlers translate that into `Result.failure`.
- Value object `Notes::ImageAttachment(filename, content_type, byte_size)` enforces: content type in {image/jpeg, image/png, image/webp, image/gif}, size at most 5 MB (`5 * 1024 * 1024`, inclusive). It describes the file; the bytes travel separately (D4). `ImageAttachment.restore` rebuilds a stored image without validating it, so tightening the limits does not make old notes unloadable. The names of the types and of the size limit are constants derived from the limits, used by the error messages and the form.
- Port `Notes::NoteRepository`: `find(id)`, `add(note, upload:)` (returns the stored note with its `id` and `created_at`), `update(note, upload:)`, `remove(id)`; `find`, `update` and `remove` raise `Notes::NoteNotFound` for an unknown id. `update` persists the aggregate's image state: it attaches the upload when there is one and purges the stored image when `note.image` is `nil`. That a new image wins over removing the old one is decided in the update handler only. Documented as a duck type with a shared RSpec contract example both the real and an in-memory implementation pass.

The domain files use no Rails and no ActiveRecord. The content type is the sniffed type (D4), so "wrong extension" is rejected by data supplied to the domain, not by guessing in the aggregate.

### D4. Application and infrastructure

- Commands: `CreateNote(title, body, image: nil)`, `UpdateNote(id, title, body, image: nil, remove_image: false)`, `DeleteNote(id)`. `image` is `Notes::ImageUpload(io, filename, content_type, byte_size)`, built in `ui` from `ActionDispatch::Http::UploadedFile`; the content type is detected from the file content with `Marcel::MimeType.for(io)`, not taken from the client. The name is not passed: for content it does not recognise, such as plain text, Marcel falls back to the extension and would accept a text file called "photo.png". `ImageUpload` replaces a blank file name with "image" (the image address ends with the name) and drops what the database cannot store.
- Command handlers succeed with the note's id. An unknown id is not a validation failure: handlers and `GetNote` raise `Notes::NoteNotFound`, which `ui` turns into a not-found response.
- Commands and queries take request values as they are: `id` is parsed by `Notes::NoteId` (anything but digits becomes `nil`, so `"1abc"` is not read as 1), and `remove_image` is true only for `true` or `"1"`.
- Create and update handlers collect text and image errors so that a form shows both.
- Queries: `ListNotes` and `GetNote(id)` return read models `Notes::NoteSummary` and `Notes::NoteDetail` (`Data`, including `image_url_params`, the arguments of `rails_service_blob_path`, or `nil`). Query handlers live in `infrastructure/`, read through the AR model with `includes(image_attachment: :blob)` (no N+1) and never build aggregates.
- Persistence: AR model `Notes::NoteRecord` (table `notes`: `title` string not null, `body` text not null default "", timestamps, index on `created_at`) with `has_one_attached :image`. `ActiveRecordNoteRepository` maps record ↔ aggregate, wraps note and attachment changes in one transaction, and attaches or purges the image. It uploads the file inside that transaction: ActiveStorage on its own uploads after the commit, when the old image is already detached, so a failed upload would lose it. A failed domain validation happens before anything is written, so a failed edit leaves the old image untouched.
- Active Storage's direct upload endpoint is shadowed in `config/routes.rb` and answers `404`: it would store any file without a note or a check. The other Active Storage routes stay, images are served through them.
- Delete: the repository destroys the record; `has_one_attached` purges the blob in a background job (the test environment uses the `:test` queue adapter).
- Events: after each successful command the handler publishes `NoteCreated/Updated/Deleted` (id only).
- Live updates: an event subscriber in `ui/` (`Notes::BroadcastNoteChanges`) uses `Turbo::StreamsChannel.broadcast_*_to "notes"` to prepend the note's frame, replace the card inside it, or remove the frame, rendering `Notes::NoteCardComponent` from a read model fetched through the query bus. The page subscribes with `turbo_stream_from "notes"`. Development uses the async Action Cable adapter; production adapter is out of scope (local only).

### D5. UI (reference patterns; updates `docs/ui-guide.md`)

- Routes: `root "notes/notes#index"` and `resources :notes, only: %i[index show new create edit update destroy], controller: "notes/notes"`. `show` renders one card: it is the address of a note and what cancelling an edit loads into the frame.
- Page structure: a `turbo_frame_tag "new_note"` holding the create form, a `notes` list container, and one frame `note_<id>` per card (named as `dom_id` would; read models are not ActiveModel objects). Edit replaces the card's frame with the edit form; cancel and a successful update return the card.
- Responses: success → Turbo Stream (`prepend`, `replace`, `remove`) or HTML for non-Turbo requests; validation failure → re-rendered form with status `422`. The creating tab gets its card from the stream response and again from the broadcast. It stays one card because Turbo's `prepend` first removes a child with the same id. An update broadcast targets the card (`note_<id>_card`), not the frame, so a tab that is editing that note keeps its form. A missing note is a `404` page, wrapped in the requested frame for frame requests.
- Components: `Notes::NoteCardComponent`, `Notes::NoteFormComponent`, `Notes::NoteListComponent` (list and empty state); shared `Shared::ButtonComponent` and `Shared::FormFieldComponent`. Tokens in `@theme` are introduced here (colors, spacing, radius, font), replacing the placeholder in `docs/ui-guide.md`.
- Stimulus: `notes--image-preview` (shows the chosen file name and a client-side preview, warns on files over 5 MB; the server stays authoritative). Loaded from `app/contexts/notes/ui/javascript/controllers/notes` through an extra importmap pin and asset path (new ADR 0006); identifier uses the context prefix.

### D6. Enforcement of layer rules

- Packwerk: package for the root plus `app/contexts/notes` (`enforce_dependencies`; depends on `app/shared` and, for the Rails base classes, on the root); `app/shared` is a package every context may depend on. Packwerk 3 has no privacy check (it moved to the `packwerk-extensions` gem, which we do not add), so `public/` as the only entry point is checked by the architecture spec below.
- Packwerk checks packages, not layers (D1). A plain RSpec "architecture" spec parses Ruby files and templates (Prism, so comments and strings do not count) and checks by directory. Each layer may use only these layers of its context: `domain` → `domain`; `application` → `application`, `domain`; `infrastructure` → `infrastructure`, `application`, `domain`; `ui` → `ui`, `application`, `domain` (constants and errors); `public` → `public`, `application`, `domain`; `registration.rb` → all. No Rails framework constants in `domain/`; no Active Record or Active Storage in `application/`, `ui/`, `public/`; no Action Cable, Action Controller, Action Dispatch, Action View or Turbo in `application/`, `public/`. Code outside a context references only its `public/` constants (the composition root and routes excepted). A constant named in a string (`constantize`, `class_name:`) goes unnoticed. It runs in `bin/ci`.

### Where the ADRs go

- ADR 0004: context layout, autoload roots and view paths (D1, D6).
- ADR 0005: buses, result and composition root (D2).
- ADR 0006: context-local Stimulus controllers and assets (D5, last bullet).
- ADR 0003 gets a short addendum when the first E2E test is added.

## Risks / Trade-offs

- [Packwerk sees neither layers nor privacy] → the architecture spec in D6 is part of `bin/ci`; revisit if it proves too weak.
- [Unbounded list without pagination] → acceptable for a pilot; the performance review will note it, and pagination is a follow-up change.
- [Bus and composition root look heavy for CRUD] → deliberate: this is the reference pattern; ADR 0001 allows documented exceptions for trivial cases later.
- [Duplicate cards from response plus broadcast] → ids are stable and Turbo's `prepend` replaces a card with the same id; covered by a request spec and the E2E test.
- [Async Action Cable in development only] → fine for local use; flagged in ADR 0005 if deployment is ever planned.
- [Content type detection depends on Marcel reading the file] → tests cover a renamed text file and a PDF.
