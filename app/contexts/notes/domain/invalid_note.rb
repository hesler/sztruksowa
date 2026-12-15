module Notes
  # A note or its image breaks a rule. Errors are { attribute => [messages] }.
  class InvalidNote < Shared::DomainError
  end
end
