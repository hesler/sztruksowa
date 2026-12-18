module Shared
  # Synchronous, in-process domain events on top of ActiveSupport::Notifications.
  class EventBus
    def initialize
      @subscriptions = []
    end

    def publish(event)
      ActiveSupport::Notifications.instrument(channel(event.class), event: event)
    end

    def subscribe(event_class)
      subscription = ActiveSupport::Notifications.subscribe(channel(event_class)) do |*, payload|
        yield payload[:event]
      end
      @subscriptions << subscription
      subscription
    end

    def unsubscribe(subscription)
      ActiveSupport::Notifications.unsubscribe(subscription)
      @subscriptions.delete(subscription)
    end

    def clear
      @subscriptions.dup.each { |subscription| unsubscribe(subscription) }
    end

    private

    def channel(event_class)
      "#{event_class.name}.domain_events"
    end
  end
end
