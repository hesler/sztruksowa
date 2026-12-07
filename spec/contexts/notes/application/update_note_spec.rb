require "rails_helper"
require "support/note_command_context"

RSpec.describe Notes::Commands::UpdateNoteHandler do
  include_context "with note command collaborators"

  subject(:handler) { described_class.new(repository: repository, events: events) }

  let(:id) { existing_note(image: "old.png").id }

  def update(id: self.id, title: "Buy oat milk", body: "1 liter", **options)
    handler.call(Notes::Commands::UpdateNote.new(id: id, title: title, body: body, **options))
  end

  it "stores the new texts, keeps the image and returns the id" do
    result = update

    expect(result.value!).to eq(id)
    expect(repository.find(id)).to have_attributes(title: "Buy oat milk", body: "1 liter")
    expect(repository.find(id).image.filename).to eq("old.png")
  end

  it "accepts the id as a request parameter" do
    expect(update(id: id.to_s).value!).to eq(id)
  end

  it "drops NUL bytes from the title and the body" do
    update(title: "Buy\u0000 oat milk", body: "1\u0000 liter")

    expect(repository.find(id)).to have_attributes(title: "Buy oat milk", body: "1 liter")
  end

  it "replaces the image" do
    update(image: upload("new.png"))

    expect(repository.find(id).image.filename).to eq("new.png")
  end

  it "removes the image" do
    update(remove_image: true)

    expect(repository.find(id).image).to be_nil
  end

  it "reads the value of a ticked remove-image checkbox" do
    update(remove_image: "1")

    expect(repository.find(id).image).to be_nil
  end

  it "keeps the image for the value of an unticked checkbox" do
    update(remove_image: "0")

    expect(repository.find(id).image.filename).to eq("old.png")
  end

  it "prefers a new image over removing" do
    update(image: upload("new.png"), remove_image: true)

    expect(repository.find(id).image.filename).to eq("new.png")
  end

  it "publishes NoteUpdated once" do
    update

    expect(published).to eq([ Notes::NoteUpdated.new(id: id) ])
  end

  it "stores line breaks as LF" do
    update(body: "one\r\ntwo\rthree\n")

    expect(repository.find(id).body).to eq("one\ntwo\nthree\n")
  end

  it "reports the text and the image problems together and changes nothing" do
    result = update(title: "", image: upload("new.pdf", content_type: "application/pdf"))

    expect(result.errors.keys).to contain_exactly(:title, :image)
    expect(repository.find(id)).to have_attributes(title: "Buy milk", body: "2 liters")
    expect(repository.find(id).image.filename).to eq("old.png")
    expect(published).to be_empty
  end

  it "keeps the image when only the title is invalid" do
    result = update(title: "", image: upload("new.png"))

    expect(result.errors).to eq(title: [ "is required" ])
    expect(repository.find(id).image.filename).to eq("old.png")
  end

  [ "999", "abc", "1abc", "", nil ].each do |unknown|
    it "raises NoteNotFound for the id #{unknown.inspect}" do
      id

      expect { update(id: unknown) }.to raise_error(Notes::NoteNotFound)
      expect(published).to be_empty
    end
  end
end
