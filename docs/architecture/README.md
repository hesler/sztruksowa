# Architecture

A modular monolith in Rails. Each **context** (bounded context) is a self-contained slice of the domain with its own language and model. Rationale for decisions lives in [`docs/adr/`](../adr/).

## Directory layout

```
app/
  contexts/                 # autoload root: Orders::Domain::Order == app/contexts/orders/domain/order.rb
    <context>/
      package.yml           # Packwerk: dependencies and public API
      public/               # the only things other contexts may use
      domain/               # aggregates, value objects, events, domain services, ports (interfaces)
      application/
        commands/           # Command (data) + Handler (use-case logic)
        queries/            # Query + read model (struct/hash), read-only
      infrastructure/       # ActiveRecord models, repositories, ActiveStorage adapters
      ui/                   # controllers, ERB views, ViewComponents, Stimulus controllers
  shared/                   # command bus, event bus, base classes, shared types
```

`ui/` and views still have to fit Rails conventions (view paths, routing). How exactly is decided in an ADR after the first walking skeleton.

## Dependency rules

```
ui  ──►  application  ──►  domain  ◄──  infrastructure
```

- `domain` depends on nothing but plain Ruby (no Rails, no AR, no ActiveSupport beyond the basics).
- `application` orchestrates: loads an aggregate through a port, calls domain logic, saves, publishes events.
- `infrastructure` implements ports (e.g. `OrderRepository`) on top of ActiveRecord.
- `ui` calls only `application` (commands and queries).

## CQRS

- **Command**: an immutable object carrying intent (`PlaceOrder.new(...)`) plus a handler. Returns a simple result (success or validation errors). Changes state through a repository.
- **Query**: an object with parameters plus an executing class. Reads directly from the database (SQL or AR in `infrastructure`) into read models. Does not use aggregates.
- One database for reads and writes. We separate models and code paths, not infrastructure.

## Communication between contexts

1. Synchronous: through a class in `public/` (Packwerk enforces the boundaries).
2. Asynchronous: domain events published on the event bus (`ActiveSupport::Notifications`), handled by handlers in other contexts.

## Hotwire

Controllers return HTML or a Turbo Stream. Turbo broadcasts that update multiple clients are triggered from the `application` or `ui` layer (an event handler), not from AR models.

## SOLID in practice

- **S**: one handler = one use case; one component = one responsibility.
- **O/L**: new behavior comes from a new handler or a new port implementation, not from editing existing code.
- **I**: small ports (interfaces), one per need.
- **D**: `application` depends on ports, not on AR. Implementations are injected.

## Enforcement

`bin/packwerk check` runs in CI. Architecture rules that can be checked automatically go into Packwerk or specs; the rest is covered by review (the `review-architecture` agent).
