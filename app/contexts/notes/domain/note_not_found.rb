module Notes
  # No note has the given id.
  class NoteNotFound < Shared::DomainError
    def initialize(id)
      super("note #{id} was not found")
    end
  end
end
