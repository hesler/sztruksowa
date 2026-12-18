module Notes
  # Wires the notes context to the application's buses. Called by the composition
  # root (config/initializers/contexts.rb) at boot and after every code reload.
  module Registration
    def self.register(commands:, queries:, events:)
      collaborators = { repository: ActiveRecordNoteRepository.new, events: events }

      commands.register(Commands::CreateNote, Commands::CreateNoteHandler.new(**collaborators))
      commands.register(Commands::UpdateNote, Commands::UpdateNoteHandler.new(**collaborators))
      commands.register(Commands::DeleteNote, Commands::DeleteNoteHandler.new(**collaborators))
      queries.register(Queries::ListNotes, ListNotesHandler.new)
      queries.register(Queries::GetNote, GetNoteHandler.new)

      broadcasts = BroadcastNoteChanges.new(queries: queries)
      events.subscribe(NoteCreated) { |event| broadcasts.created(event) }
      events.subscribe(NoteUpdated) { |event| broadcasts.updated(event) }
      events.subscribe(NoteDeleted) { |event| broadcasts.deleted(event) }
    end
  end
end
