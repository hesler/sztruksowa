require "rails_helper"
require "stringio"

RSpec.describe "Note queries" do
  let(:repository) { Notes::ActiveRecordNoteRepository.new }

  def add(title, image: nil)
    upload = image && Notes::ImageUpload.new(
      io: StringIO.new("x" * 16), filename: image, content_type: "image/png", byte_size: 16
    )
    note = Notes::Note.create(title: title, body: "#{title} body", image: upload&.to_attachment)
    repository.add(note, upload: upload).id
  end

  def sql_queries
    queries = []
    record = lambda do |*, payload|
      queries << payload[:sql] unless payload[:cached] || %w[SCHEMA TRANSACTION].include?(payload[:name])
    end
    ActiveSupport::Notifications.subscribed(record, "sql.active_record") { yield }
    queries
  end

  describe Notes::ListNotesHandler do
    subject(:notes) { described_class.new.call(Notes::Queries::ListNotes.new) }

    it "lists the newest note first, whatever the ids say" do
      second = add("Second")
      first = add("First")
      Notes::NoteRecord.where(id: first).update_all(created_at: 1.hour.ago)

      expect(notes.map(&:id)).to eq([ second, first ])
    end

    it "orders notes created at the same moment by id, newest first" do
      ids = [ add("One"), add("Two"), add("Three") ]
      Notes::NoteRecord.update_all(created_at: Time.current)

      expect(notes.map(&:id)).to eq(ids.reverse)
    end

    it "returns summaries with the texts and what links to the image" do
      id = add("Buy milk", image: "milk.png")
      blob = Notes::NoteRecord.find(id).image.blob

      expect(notes).to eq([ Notes::NoteSummary.new(
        id: id, title: "Buy milk", body: "Buy milk body",
        image_url_params: { signed_id: blob.signed_id, filename: "milk.png" }
      ) ])
    end

    it "has no image link for a note without an image" do
      add("Plain")

      expect(notes.first.image_url_params).to be_nil
    end

    it "is empty without notes" do
      expect(notes).to eq([])
    end

    it "loads 10 notes with images in three queries" do
      10.times { |number| add("Note #{number}", image: "#{number}.png") }

      queries = sql_queries { described_class.new.call(Notes::Queries::ListNotes.new) }

      # Notes, their attachments, their blobs.
      expect(queries.size).to eq(3), queries.join("\n")
    end
  end

  describe Notes::GetNoteHandler do
    def get(id)
      described_class.new.call(Notes::Queries::GetNote.new(id: id))
    end

    it "returns the detail of a note, also for an id from a request" do
      id = add("Buy milk", image: "milk.png")
      record = Notes::NoteRecord.find(id)

      expect(get(id.to_s)).to eq(Notes::NoteDetail.new(
        id: id, title: "Buy milk", body: "Buy milk body", created_at: record.created_at,
        image_url_params: { signed_id: record.image.blob.signed_id, filename: "milk.png" }
      ))
    end

    it "raises NoteNotFound for an unknown id" do
      expect { get(add("Here") + 1) }.to raise_error(Notes::NoteNotFound)
    end

    it "raises NoteNotFound for an id that only starts with digits" do
      id = add("Here")

      expect { get("#{id}abc") }.to raise_error(Notes::NoteNotFound)
    end
  end
end
