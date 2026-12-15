require "rails_helper"

RSpec.describe Notes::Registration do
  let(:commands) { Shared::CommandBus.new }
  let(:queries) { Shared::QueryBus.new }
  let(:events) { Shared::EventBus.new }

  # Event buses share ActiveSupport::Notifications, so the application's own
  # subscribers are dropped here and wired again afterwards.
  before do
    Shared::Buses.reset!
    described_class.register(commands: commands, queries: queries, events: events)
  end

  after do
    events.clear
    Rails.application.reloader.prepare!
  end

  it "registers the commands and queries of notes on the given buses" do
    id = commands.call(Notes::Commands::CreateNote.new(title: "Buy milk", body: "")).value!
    commands.call(Notes::Commands::UpdateNote.new(id: id, title: "Buy oat milk", body: ""))

    expect(queries.call(Notes::Queries::GetNote.new(id: id)).title).to eq("Buy oat milk")
    expect(queries.call(Notes::Queries::ListNotes.new).map(&:id)).to eq([ id ])

    commands.call(Notes::Commands::DeleteNote.new(id: id))
    expect(queries.call(Notes::Queries::ListNotes.new)).to be_empty
  end

  it "broadcasts the changes published on the given event bus" do
    ActionCable.server.pubsub.clear

    id = commands.call(Notes::Commands::CreateNote.new(title: "Buy milk", body: "")).value!
    commands.call(Notes::Commands::UpdateNote.new(id: id, title: "Buy oat milk", body: ""))
    commands.call(Notes::Commands::DeleteNote.new(id: id))

    expect(ActionCable.server.pubsub.broadcasts("notes").size).to eq(3)
  end
end
