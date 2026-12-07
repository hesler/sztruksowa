module Notes
  # Describes the image of a note; the bytes travel separately. The content type
  # must be the one detected from the file content, not the one the client claims.
  ImageAttachment = Data.define(:filename, :content_type, :byte_size) do
    def initialize(filename:, content_type:, byte_size:)
      errors = []
      unless self.class::CONTENT_TYPES.include?(content_type)
        errors << "must be a JPEG, PNG, WebP or GIF image"
      end
      errors << "is too large (maximum is 5 MB)" if byte_size > self.class::MAX_BYTE_SIZE
      raise InvalidNote.new(errors: { image: errors }) if errors.any?

      super
    end
  end

  ImageAttachment::CONTENT_TYPES = %w[image/jpeg image/png image/webp image/gif].freeze
  ImageAttachment::MAX_BYTE_SIZE = 5 * 1024 * 1024
end
