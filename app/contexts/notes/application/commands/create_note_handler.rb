module Notes
  module Commands
    # Succeeds with the id of the new note.
    class CreateNoteHandler
      include NoteInput

      def initialize(repository:, events:)
        @repository = repository
        @events = events
      end

      def call(command)
        errors = {}
        image = collect_errors(errors) { command.image&.to_attachment }
        note = collect_errors(errors) do
          Note.create(title: clean_text(command.title), body: clean_text(command.body), image: image)
        end
        return Shared::Result.failure(errors) if errors.any?

        id = @repository.add(note, upload: command.image).id
        @events.publish(NoteCreated.new(id: id))
        Shared::Result.success(id)
      end
    end
  end
end
