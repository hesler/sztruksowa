require "rails_helper"
require "support/note_command_context"

RSpec.describe Notes::Commands::DeleteNoteHandler do
  include_context "with note command collaborators"

  subject(:handler) { described_class.new(repository: repository, events: events) }

  let!(:id) { existing_note.id }

  def delete(id)
    handler.call(Notes::Commands::DeleteNote.new(id: id))
  end

  it "removes the note and returns its id" do
    expect(delete(id.to_s).value!).to eq(id)
    expect { repository.find(id) }.to raise_error(Notes::NoteNotFound)
  end

  it "publishes NoteDeleted once" do
    delete(id)

    expect(published).to eq([ Notes::NoteDeleted.new(id: id) ])
  end

  [ "999", "1abc" ].each do |unknown|
    it "raises NoteNotFound for the id #{unknown.inspect} and removes nothing" do
      expect { delete(unknown) }.to raise_error(Notes::NoteNotFound)
      expect(repository.find(id).title).to eq("Buy milk")
      expect(published).to be_empty
    end
  end
end
