# ADR 0004: Context layout and autoloading

Status: accepted

## Context

ADR 0001 fixes the layers of a context but not how Rails loads them. We want short constant names (`Notes::Note`, not `Notes::Domain::Note`), views and controllers that live inside the context, and boundaries that tools can check.

## Decision

### Layout

```
app/contexts/<context>/
  package.yml
  registration.rb         # wiring of the context (ADR 0005)
  public/                 # what other contexts may call
  domain/                 # and domain/events/
  application/            # commands/, queries/, read_models/, event handlers
  infrastructure/
  ui/                     # controllers/, components/, views/
app/shared/               # shared kernel, namespace Shared; UI in ui/components/
```

### Autoloading

`config/initializers/contexts.rb` registers each of these directories as a Zeitwerk root directory with the context as its namespace: `public`, `domain`, `domain/events`, `application`, `application/read_models`, `infrastructure`, `ui`, `ui/controllers`, `ui/components`. `app/shared`, `app/shared/ui` and `app/shared/ui/components` are roots of the `Shared` namespace.

| File | Constant |
|---|---|
| `app/contexts/notes/domain/note.rb` | `Notes::Note` |
| `app/contexts/notes/domain/events/note_created.rb` | `Notes::NoteCreated` |
| `app/contexts/notes/application/commands/create_note.rb` | `Notes::Commands::CreateNote` |
| `app/contexts/notes/ui/controllers/notes_controller.rb` | `Notes::NotesController` |
| `app/shared/result.rb` | `Shared::Result` |

Each context's `ui/views/` is added to the view paths, so `Notes::NotesController` renders `notes/notes/index` from `app/contexts/notes/ui/views/notes/notes/index.html.erb`.

We do not use Zeitwerk's `collapse`. It yields the same names, but Packwerk builds its constant map from the root directories only, so it silently ignores references to constants in collapsed directories.

### Enforcement

- Packwerk packages: the root, `app/shared` and one per context. Each context sets `enforce_dependencies` and depends on `app/shared` and on the root (for the Rails base classes). Another context is added to that list only when its `public/` API is used.
- Packwerk 3 checks dependencies only. Privacy ("other contexts use `public/` only") moved to the `packwerk-extensions` gem, which we do not add.
- Layer rules, and the privacy rule, are not visible to Packwerk. They are covered by an architecture spec (`spec/architecture/layers_spec.rb`) and by review.

## Consequences

- Names must be unique per context across layers. ActiveRecord models take the `Record` suffix.
- A new context or layer directory is picked up at boot; restart the server after creating one.
- A new directory that should not appear in constant names must be added to the list in the initializer.
