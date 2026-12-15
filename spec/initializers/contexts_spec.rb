require "rails_helper"
require "tmpdir"

RSpec.describe ContextLayout do
  describe "autoloading a context" do
    let(:root) { Pathname(Dir.mktmpdir) }
    let(:loader) { Zeitwerk::Loader.new.tap(&:enable_reloading) }

    before do
      write "contexts/throwaway_context/domain/thing.rb", "ThrowawayContext::Thing"
      write "contexts/throwaway_context/domain/events/thing_happened.rb", "ThrowawayContext::ThingHappened"
      write "contexts/throwaway_context/application/commands/do_thing.rb", "ThrowawayContext::Commands::DoThing"
      write "contexts/throwaway_context/application/read_models/thing_summary.rb", "ThrowawayContext::ThingSummary"
      write "contexts/throwaway_context/infrastructure/thing_record.rb", "ThrowawayContext::ThingRecord"
      write "contexts/throwaway_context/ui/controllers/things_controller.rb", "ThrowawayContext::ThingsController"
      write "contexts/throwaway_context/ui/components/thing_component.rb", "ThrowawayContext::ThingComponent"
      write "contexts/throwaway_context/public/thing_api.rb", "ThrowawayContext::ThingApi"
      write "shared/ui/components/throwaway_component.rb", "Shared::ThrowawayComponent"
      root.join("contexts/throwaway_context/ui/views").mkpath

      loader.push_dir(root.join("contexts").to_s)
      described_class.register(loader, contexts_path: root.join("contexts"), shared_path: root.join("shared"))
      loader.setup
    end

    after do
      loader.unload
      loader.unregister
      Object.send(:remove_const, :ThrowawayContext)
      FileUtils.remove_entry(root)
    end

    def write(path, constant)
      file = root.join(path)
      file.dirname.mkpath
      file.write("#{constant} = Class.new\n")
    end

    it "leaves the layer directory out of the constant name" do
      expect(%w[
        ThrowawayContext::Thing
        ThrowawayContext::ThingHappened
        ThrowawayContext::Commands::DoThing
        ThrowawayContext::ThingSummary
        ThrowawayContext::ThingRecord
        ThrowawayContext::ThingsController
        ThrowawayContext::ThingComponent
        ThrowawayContext::ThingApi
        Shared::ThrowawayComponent
      ].map { |name| name.constantize.name }).to all(be_present)
    end

    it "finds the view directories of every context" do
      expect(described_class.view_paths(root.join("contexts")))
        .to eq([ root.join("contexts/throwaway_context/ui/views") ])
    end
  end

  describe "the application's autoloader" do
    # Packwerk maps constants to files from these root directories.
    subject(:roots) { Rails.autoloaders.main.dirs(namespaces: true) }

    it "namespaces app/shared as Shared" do
      expect(roots[Rails.root.join("app/shared").to_s]).to eq(Shared)
    end

    it "namespaces the layer directories of the notes context as Notes" do
      directories = %w[
        domain domain/events application application/read_models infrastructure ui ui/controllers ui/components
      ].map { |layer| Rails.root.join("app/contexts/notes", layer).to_s }

      expect(roots.slice(*directories)).to eq(directories.index_with(Notes))
    end
  end
end
