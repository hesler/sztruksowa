require "rails_helper"
require "support/note_repository_examples"

RSpec.describe Notes::ActiveRecordNoteRepository do
  include ActiveJob::TestHelper

  subject(:repository) { described_class.new }

  it_behaves_like "a note repository"

  def image(filename)
    Notes::ImageAttachment.new(filename: filename, content_type: "image/png", byte_size: 16)
  end

  def upload(filename, io: StringIO.new("x" * 16))
    Notes::ImageUpload.new(io: io, filename: filename, content_type: "image/png", byte_size: 16)
  end

  def add_with_image(filename = "old.png")
    note = Notes::Note.create(title: "Buy milk", body: "2 liters", image: image(filename))
    repository.add(note, upload: upload(filename))
  end

  def blob_of(id)
    Notes::NoteRecord.find(id).image.blob
  end

  def stored_files
    Dir.glob("#{ActiveStorage::Blob.service.root}/**/*").count { |path| File.file?(path) }
  end

  it "stores the whole file even when the upload was already read" do
    io = StringIO.new("x" * 16).tap(&:read)
    note = Notes::Note.create(title: "Read", body: "", image: image("read.png"))

    id = repository.add(note, upload: upload("read.png", io: io)).id

    expect(blob_of(id).download).to eq("x" * 16)
  end

  it "keeps the content type it was given instead of guessing again" do
    attachment = Notes::ImageAttachment.new(filename: "photo.png", content_type: "image/webp", byte_size: 16)
    note = Notes::Note.create(title: "Typed", body: "", image: attachment)

    id = repository.add(note, upload: upload("photo.png").with(content_type: "image/webp")).id

    expect(blob_of(id).content_type).to eq("image/webp")
  end

  it "loads a note whose image breaks limits that were tightened since" do
    id = add_with_image.id
    stub_const("Notes::ImageAttachment::MAX_BYTE_SIZE", 1)
    stub_const("Notes::ImageAttachment::CONTENT_TYPES", [])

    expect(repository.find(id).image).to have_attributes(filename: "old.png", byte_size: 16)
  end

  describe "an update that fails" do
    let!(:id) { add_with_image.id }
    let!(:old_blob) { blob_of(id) }
    let(:note) { repository.find(id).tap { |note| note.attach_image(image("new.png")) } }

    def expect_untouched
      perform_enqueued_jobs(only: ActiveStorage::PurgeJob)

      expect(repository.find(id)).to have_attributes(title: "Buy milk", image: image("old.png"))
      expect(blob_of(id)).to eq(old_blob)
      expect(old_blob.download).to eq("x" * 16)
    end

    it "keeps the old image when the file cannot be stored" do
      note.revise(title: "Changed", body: note.body)
      allow(ActiveStorage::Blob.service).to receive(:upload).and_raise(Errno::ENOSPC)

      expect { repository.update(note, upload: upload("new.png")) }.to raise_error(Errno::ENOSPC)

      expect_untouched
    end

    it "keeps the old image and discards the new file when the note cannot be saved" do
      broken = Notes::Note.restore(id: id, title: nil, body: "", image: image("new.png"), created_at: note.created_at)

      expect do
        expect { repository.update(broken, upload: upload("new.png")) }
          .to raise_error(ActiveRecord::NotNullViolation)
      end.not_to change { [ ActiveStorage::Blob.count, stored_files ] }

      expect_untouched
    end
  end

  describe "discarding images" do
    let!(:id) { add_with_image.id }
    let!(:old_blob) { blob_of(id) }

    def expect_purged
      perform_enqueued_jobs(only: ActiveStorage::PurgeJob)

      expect(ActiveStorage::Blob.exists?(old_blob.id)).to be(false)
      expect(old_blob.service.exist?(old_blob.key)).to be(false)
    end

    it "purges the replaced file" do
      note = repository.find(id)
      note.attach_image(image("new.png"))
      repository.update(note, upload: upload("new.png"))

      expect_purged
    end

    it "purges a removed file" do
      note = repository.find(id)
      note.remove_image
      repository.update(note)

      expect_purged
    end

    it "purges the file of a removed note" do
      repository.remove(id)

      expect_purged
    end
  end

  [ nil, 10**30 ].each do |id|
    it "does not find a note with the id #{id.inspect}" do
      expect { repository.find(id) }.to raise_error(Notes::NoteNotFound)
    end
  end
end
