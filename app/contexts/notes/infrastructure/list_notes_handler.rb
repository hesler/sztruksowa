module Notes
  # Handles Queries::ListNotes.
  class ListNotesHandler
    def call(_query)
      NoteRecord.with_image.order(created_at: :desc, id: :desc).map do |record|
        NoteSummary.new(
          id: record.id, title: record.title, body: record.body, image_url_params: record.image_url_params
        )
      end
    end
  end
end
