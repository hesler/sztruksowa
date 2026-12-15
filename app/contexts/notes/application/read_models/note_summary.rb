module Notes
  # A note in the list. +image_url_params+ are the arguments of
  # rails_service_blob_path, or nil without an image.
  NoteSummary = Data.define(:id, :title, :body, :image_url_params)
end
