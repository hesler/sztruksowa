module Notes
  module Commands
    # Succeeds with the id of the deleted note. Raises NoteNotFound for an
    # unknown id.
    class DeleteNoteHandler
      def initialize(repository:, events:)
        @repository = repository
        @events = events
      end

      def call(command)
        @repository.remove(command.id)
        @events.publish(NoteDeleted.new(id: command.id))
        Shared::Result.success(command.id)
      end
    end
  end
end
