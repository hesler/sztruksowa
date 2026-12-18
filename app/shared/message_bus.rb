module Shared
  # Dispatches a message to the single handler registered for its class.
  class MessageBus
    MissingHandler = Class.new(StandardError)
    DuplicateHandler = Class.new(StandardError)

    def initialize
      @handlers = {}
    end

    def register(message_class, handler)
      raise DuplicateHandler, "#{message_class} already has a handler" if @handlers.key?(message_class)

      @handlers[message_class] = handler
    end

    def call(message)
      handler = @handlers.fetch(message.class) do
        raise MissingHandler, "no handler registered for #{message.class}"
      end
      handler.call(message)
    end
  end
end
