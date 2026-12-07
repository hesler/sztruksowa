module Notes
  # Notes::NoteRepository on top of ActiveRecord and ActiveStorage.
  class ActiveRecordNoteRepository
    def find(id)
      to_note(record_for(id))
    end

    def add(note, upload: nil)
      record = NoteRecord.new
      save(record, note, upload: upload)
      to_note(record)
    end

    def update(note, upload: nil, remove_image: false)
      save(record_for(note.id), note, upload: upload, remove_image: remove_image)
    end

    def remove(id)
      record_for(id).destroy!
    end

    private

    def record_for(id)
      NoteRecord.find_by(id: id) || raise(NoteNotFound.new(id))
    end

    # The file is stored inside the transaction. ActiveStorage on its own uploads
    # after the commit, when the previous image is already gone.
    def save(record, note, upload:, remove_image: false)
      blob = nil
      NoteRecord.transaction(requires_new: true) do
        blob = store(upload) if upload
        record.assign_attributes(title: note.title, body: note.body)
        if blob
          record.image = blob
        elsif remove_image
          record.image = nil
        end
        record.save!
      rescue StandardError
        # The rollback drops the blob's row, but not its file.
        blob&.service&.delete(blob.key)
        raise
      end
    end

    # Keeps the content type of the upload: it is the one the domain accepted.
    def store(upload)
      upload.io.rewind
      ActiveStorage::Blob.create_and_upload!(
        io: upload.io, filename: upload.filename, content_type: upload.content_type,
        identify: false, metadata: { identified: true }
      )
    end

    def to_note(record)
      Note.restore(
        id: record.id, title: record.title, body: record.body,
        image: image_of(record), created_at: record.created_at
      )
    end

    def image_of(record)
      return unless record.image.attached?

      blob = record.image.blob
      ImageAttachment.new(filename: blob.filename.to_s, content_type: blob.content_type, byte_size: blob.byte_size)
    end
  end
end
