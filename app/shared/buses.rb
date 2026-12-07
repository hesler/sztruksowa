module Shared
  # The application's bus instances. The composition root registers handlers on them.
  module Buses
    class << self
      def command
        @command ||= CommandBus.new
      end

      def query
        @query ||= QueryBus.new
      end

      def events
        @events ||= EventBus.new
      end

      def reset!
        @events&.clear
        @command = @query = @events = nil
      end
    end
  end
end
