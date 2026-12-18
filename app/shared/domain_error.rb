module Shared
  # Base class for errors raised by domain code.
  class DomainError < StandardError
    attr_reader :errors

    def initialize(message = nil, errors: {})
      @errors = errors
      super(message || errors.to_s)
    end
  end
end
