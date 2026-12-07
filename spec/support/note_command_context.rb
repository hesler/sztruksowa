require "stringio"
require "support/in_memory_note_repository"

# Collaborators for specs of the note command handlers.
RSpec.shared_context "with note command collaborators" do
  let(:repository) { InMemoryNoteRepository.new }
  let(:events) { Shared::EventBus.new }
  let(:published) { [] }

  before do
    [ Notes::NoteCreated, Notes::NoteUpdated, Notes::NoteDeleted ].each do |event_class|
      events.subscribe(event_class) { |event| published << event }
    end
  end

  after { events.clear }

  def upload(filename = "photo.png", content_type: "image/png", byte_size: 16)
    Notes::ImageUpload.new(io: StringIO.new("x"), filename: filename, content_type: content_type, byte_size: byte_size)
  end

  def existing_note(image: nil)
    attachment = image && Notes::ImageAttachment.new(filename: image, content_type: "image/png", byte_size: 16)
    note = Notes::Note.create(title: "Buy milk", body: "2 liters", image: attachment)
    repository.add(note, upload: attachment && upload(image))
  end
end
