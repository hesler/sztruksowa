module Notes
  # The notes table and the image file of a note.
  class NoteRecord < ApplicationRecord
    self.table_name = "notes"

    has_one_attached :image

    # Preload this wherever images of several notes are read.
    scope :with_image, -> { includes(image_attachment: :blob) }

    # See NoteSummary.
    def image_url_params
      return unless image.attached?

      { signed_id: image.blob.signed_id, filename: image.blob.filename.to_s }
    end
  end
end
