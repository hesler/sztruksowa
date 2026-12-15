module Shared
  # Queries read and have no side effects. Handlers return read models.
  class QueryBus < MessageBus
  end
end
