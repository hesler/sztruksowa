require "stringio"

# The contract of Notes::NoteRepository. The including group provides
# `repository`, an empty implementation of the port.
RSpec.shared_examples "a note repository" do
  upload_class = Struct.new(:io, :filename, :content_type, :byte_size)

  define_method(:upload_for) do |image|
    upload_class.new(StringIO.new("x" * image.byte_size), image.filename, image.content_type, image.byte_size)
  end

  def image(filename = "photo.png")
    Notes::ImageAttachment.new(filename: filename, content_type: "image/png", byte_size: 16)
  end

  def add(title: "Buy milk", body: "2 liters", image: nil)
    note = Notes::Note.create(title: title, body: body, image: image)
    repository.add(note, upload: image && upload_for(image))
  end

  # An id that no stored note has.
  let(:unknown_id) { add.id.tap { |id| repository.remove(id) } }

  describe "#add" do
    it "returns the stored note with an id and a creation time" do
      stored = add

      expect(stored).to have_attributes(title: "Buy milk", body: "2 liters", image: nil)
      expect(stored.id).not_to be_nil
      expect(stored.created_at).not_to be_nil
    end

    it "gives every note its own id" do
      expect(add.id).not_to eq(add.id)
    end

    it "stores the image" do
      expect(repository.find(add(image: image).id).image).to eq(image)
    end
  end

  describe "#find" do
    it "returns the stored note" do
      stored = add

      expect(repository.find(stored.id))
        .to have_attributes(id: stored.id, title: "Buy milk", body: "2 liters", image: nil)
    end

    it "returns a copy, so unsaved changes are not stored" do
      id = add(image: image).id
      note = repository.find(id)
      note.rename("Changed")
      note.remove_image

      expect(repository.find(id)).to have_attributes(title: "Buy milk", image: image)
    end

    it "raises for an unknown id" do
      expect { repository.find(unknown_id) }.to raise_error(Notes::NoteNotFound)
    end
  end

  describe "#update" do
    let(:id) { add(image: image("old.png")).id }
    let(:note) { repository.find(id) }

    it "stores the new title and body and keeps the image" do
      note.revise(title: "Buy oat milk", body: "1 liter")
      repository.update(note)

      expect(repository.find(id))
        .to have_attributes(title: "Buy oat milk", body: "1 liter", image: image("old.png"))
    end

    it "keeps the creation time" do
      created_at = note.created_at
      note.rename("Later")
      repository.update(note)

      expect(repository.find(id).created_at).to eq(created_at)
    end

    it "replaces the image with the uploaded one" do
      note.attach_image(image("new.png"))
      repository.update(note, upload: upload_for(image("new.png")))

      expect(repository.find(id).image).to eq(image("new.png"))
    end

    it "prefers an upload over a removal" do
      note.attach_image(image("new.png"))
      repository.update(note, upload: upload_for(image("new.png")), remove_image: true)

      expect(repository.find(id).image).to eq(image("new.png"))
    end

    it "removes the image when asked to" do
      note.remove_image
      repository.update(note, remove_image: true)

      expect(repository.find(id).image).to be_nil
    end

    it "does not touch the image without an upload or a removal" do
      note.attach_image(image("never-uploaded.png"))
      repository.update(note)

      expect(repository.find(id).image).to eq(image("old.png"))
    end

    it "raises for a note that is gone" do
      gone = note
      repository.remove(id)

      expect { repository.update(gone) }.to raise_error(Notes::NoteNotFound)
    end
  end

  describe "#remove" do
    it "removes only that note" do
      kept = add(title: "Keep")
      removed = add(title: "Drop")
      repository.remove(removed.id)

      expect { repository.find(removed.id) }.to raise_error(Notes::NoteNotFound)
      expect(repository.find(kept.id).title).to eq("Keep")
    end

    it "raises for an unknown id" do
      expect { repository.remove(unknown_id) }.to raise_error(Notes::NoteNotFound)
    end
  end
end
