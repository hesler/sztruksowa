# Architecture

A modular monolith in Rails. Each **context** (bounded context) is a self-contained slice of the domain with its own language and model. Rationale for decisions lives in [`docs/adr/`](../adr/).

## Directory layout

```
app/
  contexts/                 # one directory per context
    <context>/
      package.yml           # Packwerk: dependencies
      registration.rb       # wires the context to the buses
      public/               # the only things other contexts may use
      domain/               # aggregates, value objects, domain services, ports (interfaces)
        events/             # domain events
      application/
        commands/           # Command (data) + Handler (use-case logic)
        queries/            # Query objects, read-only
        read_models/        # what queries return
      infrastructure/       # ActiveRecord models, repositories, query handlers, ActiveStorage adapters
      ui/
        controllers/
        components/         # ViewComponents
        views/              # ERB views, added to the view paths
        javascript/         # Stimulus controllers, in controllers/<context>/
  shared/                   # namespace Shared: buses, result, base error; ui/components/
```

Layer directories do not appear in constant names: `app/contexts/orders/domain/order.rb` is `Orders::Order`, `.../application/commands/place_order.rb` is `Orders::Commands::PlaceOrder` ([ADR 0004](../adr/0004-context-layout-and-autoloading.md)). Names are therefore unique within a context.

## Dependency rules

```
ui  ──►  application  ──►  domain  ◄──  infrastructure
```

- `domain` depends on nothing but plain Ruby (no Rails, no AR, no ActiveSupport beyond the basics).
- `application` orchestrates: loads an aggregate through a port, calls domain logic, saves, publishes events.
- `infrastructure` implements ports (e.g. `OrderRepository`) on top of ActiveRecord.
- `ui` calls `application` (commands and queries). It may also read domain constants and errors, for example the image limits or a not-found error, but it does not run domain behavior.
- `public/` uses `application` and `domain`.
- `registration.rb` is not a layer: it may use every layer of its own context, and only the composition root calls it.

## CQRS

- **Command**: an immutable object carrying intent (`PlaceOrder.new(...)`) plus a handler. Returns a `Shared::Result` (success or validation errors). Changes state through a repository.
- **Query**: an object with parameters plus an executing class. Reads directly from the database (SQL or AR in `infrastructure`) into read models. Does not use aggregates.
- One database for reads and writes. We separate models and code paths, not infrastructure.
- Commands and queries go through `Shared::Buses`. Each context's `registration.rb` registers its handlers, and the composition root, `config/initializers/contexts.rb`, calls it ([ADR 0005](../adr/0005-buses-result-and-composition-root.md)).

## Communication between contexts

1. Direct calls: through a class in `public/`.
2. Domain events published on `Shared::EventBus` (`ActiveSupport::Notifications`; synchronous, in-process). A subscription that crosses contexts is wired only in the composition root, which hands the event to a command of the subscribing context. A context never names another context's domain events ([ADR 0005](../adr/0005-buses-result-and-composition-root.md)).

```ruby
# config/initializers/contexts.rb (illustrative names)
Shared::Buses.events.subscribe(Orders::OrderPlaced) do |event|
  Shared::Buses.command.call(Billing::Commands::IssueInvoice.new(order_id: event.id))
end
```

## Hotwire

Controllers return HTML or a Turbo Stream. Turbo broadcasts that update multiple clients are triggered from the `ui` layer (an event subscriber), not from AR models.

## SOLID in practice

- **S**: one handler = one use case; one component = one responsibility.
- **O/L**: new behavior comes from a new handler or a new port implementation, not from editing existing code.
- **I**: small ports (interfaces), one per need.
- **D**: `application` depends on ports, not on AR. Implementations are injected.

## Enforcement

Two checks run in CI:

- `bin/packwerk check`: packages use only the dependencies they declare. It does not check privacy (`public/`) or layers.
- `spec/architecture/layers_spec.rb`: code outside a context uses only its `public/` constants (the composition root and routes excepted), and inside a context each layer uses only the layers in this table:

  | From | May use | Framework constants it must not use |
  |---|---|---|
  | `domain/` | `domain` | all of Rails |
  | `application/` | `application`, `domain` | Active Record, Active Storage, Action Cable, Action Controller, Action Dispatch, Action View, Turbo |
  | `infrastructure/` | `infrastructure`, `application`, `domain` | none |
  | `ui/` | `ui`, `application`, `domain` (constants and errors) | Active Record, Active Storage |
  | `public/` | `public`, `application`, `domain` | as `application/` |
  | `registration.rb` | every layer | none |

  The spec sees which constant is used, not how, so whether `ui/` only reads from `domain` is left to review.

Architecture rules that can be checked automatically go into Packwerk or specs; the rest is covered by review (the `review-architecture` agent).
