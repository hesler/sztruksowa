module Notes
  # Handles Queries::GetNote.
  class GetNoteHandler
    def call(query)
      record = NoteRecord.with_image.find_by(id: query.id) || raise(NoteNotFound.new(query.id))

      NoteDetail.new(
        id: record.id, title: record.title, body: record.body, image_url_params: record.image_url_params,
        created_at: record.created_at
      )
    end
  end
end
