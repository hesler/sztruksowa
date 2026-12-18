module Notes
  module Commands
    # Succeeds with the id of the note. Raises NoteNotFound for an unknown id.
    class UpdateNoteHandler
      include NoteInput

      def initialize(repository:, events:)
        @repository = repository
        @events = events
      end

      def call(command)
        note = @repository.find(command.id)
        errors = {}
        image = collect_errors(errors) { command.image&.to_attachment }
        collect_errors(errors) { note.revise(title: command.title, body: command.body) }
        return Shared::Result.failure(errors) if errors.any?

        # A new image wins over a request to remove the old one.
        if image
          note.attach_image(image)
        elsif command.remove_image
          note.remove_image
        end
        @repository.update(note, upload: command.image)
        @events.publish(NoteUpdated.new(id: note.id))
        Shared::Result.success(note.id)
      end
    end
  end
end
