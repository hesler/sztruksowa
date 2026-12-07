# ADR 0005: Buses, result and composition root

Status: accepted

## Context

ADR 0001 asks for CQRS-lite with our own simple command bus and event bus, and no frameworks. We need one pattern for calling use cases and for wiring them to infrastructure.

## Decision

- `Shared::Result` is what commands return: `success(value)` or `failure(errors)`, where errors are `{ attribute => [messages] }` and can be shown by forms as they are.
- Validation problems return `Result.failure`. An unknown id is not a validation problem: command and query handlers raise the context's not-found error (such as `Notes::NoteNotFound`), which `ui` turns into a not-found response.
- `Shared::DomainError` is the base class of domain errors and carries the same errors hash.
- `Shared::CommandBus` and `Shared::QueryBus` call the one handler registered for the message class. A missing handler raises on call; a second registration raises immediately.
- Commands and queries are immutable `Data.define` objects. Handlers are plain objects with `call(message)` and keyword-injected collaborators.
- `Shared::EventBus` wraps `ActiveSupport::Notifications` with `publish(event)` and `subscribe(EventClass)`. Delivery is synchronous and in-process. Handlers publish after a successful save, never from ActiveRecord callbacks.
- `Shared::Buses` holds the application's instances (`command`, `query`, `events`).
- Registration units: each context has `app/contexts/<context>/registration.rb` (`Notes::Registration`) with `register(commands:, queries:, events:)`. It builds the context's repositories and handlers, registers them and subscribes the context to its own events. It sits outside the layers and is the one place in a context that knows application and infrastructure classes together.
- Composition root: `config/initializers/contexts.rb`, inside `Rails.application.config.to_prepare`, calls every registration unit with the application's buses. The block starts from empty buses, so it can run again, and the same file resets them before a code reload, so event subscribers are not duplicated.
- Events between contexts: subscriptions across contexts are wired only in the composition root, which hands the event to a command of the subscribing context. Contexts never name another context's domain events, neither in their layers nor in their registration unit.

## Consequences

- More ceremony than calling a class directly, in exchange for one seam for logging, transactions or later asynchronous handling.
- An exception in an event subscriber reaches the publisher, after the change has been saved.
- Tests that call `Shared::Buses.reset!` must restore the wiring with `Rails.application.reloader.prepare!`.
- No asynchronous delivery, outbox or event store. Revisit this, and the Action Cable adapter used for live updates, if the app is ever deployed.
