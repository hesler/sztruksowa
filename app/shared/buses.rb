module Shared
  # The application's bus instances. Each context's registration unit registers on
  # them; the composition root calls those units.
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
