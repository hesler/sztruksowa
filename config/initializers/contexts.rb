# Autoloading and view paths for bounded contexts (docs/adr/0004).
#
# Every layer directory is a Zeitwerk root with the context as its namespace, so
# app/contexts/notes/domain/note.rb defines Notes::Note. We do not use
# `collapse`: Packwerk builds its constant map from the root directories and
# would silently ignore references to constants in collapsed directories.
module ContextLayout
  LAYER_ROOTS = %w[
    public
    domain
    domain/events
    application
    application/read_models
    infrastructure
    ui
    ui/controllers
    ui/components
  ].freeze

  SHARED_NESTED_ROOTS = %w[ui ui/components].freeze

  class << self
    def register(loader, contexts_path:, shared_path:)
      [ shared_path, *SHARED_NESTED_ROOTS.map { |dir| shared_path.join(dir) } ].each do |dir|
        push(loader, dir, "Shared")
      end

      contexts_path.children.select(&:directory?).sort.each do |context|
        LAYER_ROOTS.each { |layer| push(loader, context.join(layer), context.basename.to_s.camelize) }
      end
    end

    def view_paths(contexts_path)
      contexts_path.glob("*/ui/views").sort
    end

    private

    def push(loader, dir, namespace_name)
      return unless dir.directory?

      unless Object.const_defined?(namespace_name, false)
        Object.const_set(namespace_name, Module.new)
      end
      loader.push_dir(dir.to_s, namespace: Object.const_get(namespace_name))
    end
  end
end

ContextLayout.register(
  Rails.autoloaders.main,
  contexts_path: Rails.root.join("app/contexts"),
  shared_path: Rails.root.join("app/shared")
)

ActiveSupport.on_load(:action_controller) do
  append_view_path ContextLayout.view_paths(Rails.root.join("app/contexts")).map(&:to_s)
end

# Event subscriptions are held by ActiveSupport::Notifications and would survive
# a code reload, so drop them before the classes are unloaded.
Rails.application.reloader.before_class_unload { Shared::Buses.reset! }

# Composition root: the one place that knows application and infrastructure
# classes together (docs/adr/0005). Runs at boot and after every code reload,
# and starts from empty buses so that running it again is safe.
Rails.application.config.to_prepare do
  Shared::Buses.reset!

  commands = Shared::Buses.command
  queries = Shared::Buses.query
  notes = { repository: Notes::ActiveRecordNoteRepository.new, events: Shared::Buses.events }

  commands.register(Notes::Commands::CreateNote, Notes::Commands::CreateNoteHandler.new(**notes))
  commands.register(Notes::Commands::UpdateNote, Notes::Commands::UpdateNoteHandler.new(**notes))
  commands.register(Notes::Commands::DeleteNote, Notes::Commands::DeleteNoteHandler.new(**notes))
  queries.register(Notes::Queries::ListNotes, Notes::ListNotesHandler.new)
  queries.register(Notes::Queries::GetNote, Notes::GetNoteHandler.new)

  broadcasts = Notes::BroadcastNoteChanges.new(queries: queries)
  Shared::Buses.events.subscribe(Notes::NoteCreated) { |event| broadcasts.created(event) }
  Shared::Buses.events.subscribe(Notes::NoteUpdated) { |event| broadcasts.updated(event) }
  Shared::Buses.events.subscribe(Notes::NoteDeleted) { |event| broadcasts.deleted(event) }
end
