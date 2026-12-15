require "rails_helper"

# Through the application's buses, so that the subscriptions of the composition
# root are covered too.
RSpec.describe Notes::BroadcastNoteChanges do
  before { ActionCable.server.pubsub.clear }

  def broadcasts
    ActionCable.server.pubsub.broadcasts("notes").map do |message|
      Nokogiri::HTML5.fragment(JSON.parse(message)).at_css("turbo-stream")
    end
  end

  def content_of(stream)
    Nokogiri::HTML5.fragment(stream.at_css("template").inner_html)
  end

  def command(command)
    Shared::Buses.command.call(command)
  end

  def create_note
    id = command(Notes::Commands::CreateNote.new(title: "Buy milk", body: "2 liters")).value!
    ActionCable.server.pubsub.clear
    id
  end

  it "prepends the card of a new note to the list" do
    id = command(Notes::Commands::CreateNote.new(title: "Buy milk", body: "2 liters")).value!

    expect(broadcasts.map { |stream| [ stream["action"], stream["target"] ] }).to eq([ [ "prepend", "notes" ] ])
    expect(content_of(broadcasts.first).at_css("turbo-frame#note_#{id} h2").text.strip).to eq("Buy milk")
  end

  # Only the card, not its frame: a tab that is editing the note shows no card,
  # so it keeps its form and what was typed into it.
  it "replaces the card of a changed note" do
    id = create_note

    command(Notes::Commands::UpdateNote.new(id: id, title: "Buy oat milk", body: ""))

    expect(broadcasts.map { |stream| [ stream["action"], stream["target"] ] }).to eq([ [ "replace", "note_#{id}_card" ] ])
    content = content_of(broadcasts.first)
    expect(content.at_css("article#note_#{id}_card h2").text.strip).to eq("Buy oat milk")
    expect(content.css("turbo-frame")).to be_empty
  end

  it "removes the card of a deleted note" do
    id = create_note

    command(Notes::Commands::DeleteNote.new(id: id))

    expect(broadcasts.map { |stream| [ stream["action"], stream["target"] ] }).to eq([ [ "remove", "note_#{id}" ] ])
  end

  it "says nothing about a rejected change" do
    command(Notes::Commands::CreateNote.new(title: "", body: ""))

    expect(broadcasts).to be_empty
  end

  it "ignores a note that is already gone again" do
    expect { Shared::Buses.events.publish(Notes::NoteCreated.new(id: 0)) }.not_to raise_error
    expect { Shared::Buses.events.publish(Notes::NoteUpdated.new(id: 0)) }.not_to raise_error
    expect(broadcasts).to be_empty
  end

  it "renders cards while forgery protection is on" do
    ActionController::Base.allow_forgery_protection = true

    command(Notes::Commands::CreateNote.new(title: "Buy milk", body: ""))

    # Turbo sends the token of the page with the request, so the card needs none.
    expect(content_of(broadcasts.first).at_css("form[action^='/notes/']")).to be_present
  ensure
    ActionController::Base.allow_forgery_protection = false
  end
end
