module Shared
  # Outcome of a command: either a value or errors as { attribute => [messages] }.
  Result = Data.define(:value, :errors) do
    private_class_method :new, :[]

    def self.success(value = nil)
      new(value: value, errors: {})
    end

    def self.failure(errors)
      raise ArgumentError, "a failure needs at least one error" if errors.empty?

      new(value: nil, errors: errors)
    end

    def success? = errors.empty?

    def failure? = !success?

    def value!
      raise self.class::UnwrapError, "cannot unwrap a failure: #{errors}" if failure?

      value
    end
  end

  Result::UnwrapError = Class.new(StandardError)
end
