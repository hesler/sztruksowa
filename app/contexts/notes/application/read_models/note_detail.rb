module Notes
  # A single note. Has everything a NoteSummary has.
  NoteDetail = Data.define(:id, :title, :body, :image_url_params, :created_at)
end
