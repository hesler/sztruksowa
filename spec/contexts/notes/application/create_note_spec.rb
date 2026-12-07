require "rails_helper"
require "support/note_command_context"

RSpec.describe Notes::Commands::CreateNoteHandler do
  include_context "with note command collaborators"

  subject(:handler) { described_class.new(repository: repository, events: events) }

  def create(title: "Buy milk", body: "2 liters", image: nil)
    handler.call(Notes::Commands::CreateNote.new(title: title, body: body, image: image))
  end

  it "stores the note and returns its id" do
    result = create(title: "  Buy milk  ")

    expect(repository.find(result.value!)).to have_attributes(title: "Buy milk", body: "2 liters", image: nil)
  end

  it "stores the image" do
    result = create(image: upload("milk.png"))

    expect(repository.find(result.value!).image)
      .to have_attributes(filename: "milk.png", content_type: "image/png", byte_size: 16)
  end

  it "publishes NoteCreated once" do
    result = create

    expect(published).to eq([ Notes::NoteCreated.new(id: result.value!) ])
  end

  it "counts a CRLF line break as one character of the body" do
    body = "#{"a\r\n" * 4_999}ab"

    result = create(body: body)

    expect(repository.find(result.value!).body).to eq("#{"a\n" * 4_999}ab")
  end

  # PostgreSQL rejects a NUL byte in text.
  it "drops NUL bytes from the title and the body" do
    result = create(title: "Buy\u0000 milk", body: "2\u0000 liters")

    expect(repository.find(result.value!)).to have_attributes(title: "Buy milk", body: "2 liters")
  end

  describe "an invalid note" do
    let(:add_calls) { [] }

    before { allow(repository).to receive(:add) { add_calls << true } }

    it "fails with the errors, stores nothing and publishes nothing" do
      result = create(title: " ")

      expect(result.errors).to eq(title: [ "is required" ])
      expect(add_calls).to be_empty
      expect(published).to be_empty
    end

    it "requires a title of more than NUL bytes" do
      expect(create(title: "\u0000 \u0000").errors).to eq(title: [ "is required" ])
    end

    it "reports an unsupported image" do
      result = create(image: upload("doc.pdf", content_type: "application/pdf"))

      expect(result.errors).to eq(image: [ "must be a JPEG, PNG, WebP or GIF image" ])
      expect(add_calls).to be_empty
    end

    it "reports the text and the image problems together" do
      result = create(title: "", body: "a" * 10_001, image: upload(byte_size: 6 * 1024 * 1024))

      expect(result.errors.keys).to contain_exactly(:title, :body, :image)
    end
  end
end
