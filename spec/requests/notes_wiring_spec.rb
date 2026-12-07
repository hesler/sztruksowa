require "rails_helper"
require "stringio"

# Smoke test of the composition root: the application's buses, the real
# repository and ActiveStorage, with nothing wired by hand.
RSpec.describe "Notes wiring", type: :request do
  def create_note
    image = Notes::ImageUpload.new(
      io: StringIO.new("png bytes"), filename: "milk.png", content_type: "image/png", byte_size: 9
    )
    Shared::Buses.command.call(Notes::Commands::CreateNote.new(title: "Buy milk", body: "2 liters", image: image))
  end

  def get_note(id)
    Shared::Buses.query.call(Notes::Queries::GetNote.new(id: id))
  end

  it "creates a note that can be read back and whose image is served" do
    id = create_note.value!

    expect(Shared::Buses.query.call(Notes::Queries::ListNotes.new).map(&:id)).to eq([ id ])

    get rails_service_blob_path(get_note(id).image_url_params)
    follow_redirect!

    expect(response.body).to eq("png bytes")
  end

  it "updates and deletes a note" do
    id = create_note.value!

    Shared::Buses.command.call(Notes::Commands::UpdateNote.new(id: id.to_s, title: "Buy oat milk", body: ""))
    expect(get_note(id).title).to eq("Buy oat milk")

    Shared::Buses.command.call(Notes::Commands::DeleteNote.new(id: id.to_s))
    expect { get_note(id) }.to raise_error(Notes::NoteNotFound)
  end

  it "can be wired again, without keeping earlier event subscriptions" do
    received = []
    Shared::Buses.events.subscribe(Notes::NoteCreated) { |event| received << event }

    Rails.application.reloader.prepare!

    expect(create_note).to be_success
    expect(received).to be_empty
  end
end
