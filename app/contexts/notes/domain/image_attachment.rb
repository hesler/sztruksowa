module Notes
  # Describes the image of a note; the bytes travel separately. The content type
  # must be the one detected from the file content, not the one the client claims.
  # Build new images with .new and stored ones with .restore.
  ImageAttachment = Data.define(:filename, :content_type, :byte_size) do
    # For repositories only: rebuilds a stored image without validating it again,
    # so that tightening the limits does not make old notes unloadable.
    def self.restore(filename:, content_type:, byte_size:)
      # Data's own initializer sets and freezes the members, skipping the checks below.
      allocate.tap do |image|
        Data.instance_method(:initialize)
          .bind_call(image, filename: filename, content_type: content_type, byte_size: byte_size)
      end
    end

    def initialize(filename:, content_type:, byte_size:)
      errors = []
      unless self.class::CONTENT_TYPES.include?(content_type)
        errors << "must be a #{self.class::TYPES_LABEL} image"
      end
      if byte_size > self.class::MAX_BYTE_SIZE
        errors << "is too large (maximum is #{self.class::MAX_SIZE_LABEL})"
      end
      raise InvalidNote.new(errors: { image: errors }) if errors.any?

      super
    end
  end

  # The accepted content types, with the names people know them by.
  ImageAttachment::TYPE_NAMES = {
    "image/jpeg" => "JPEG", "image/png" => "PNG", "image/webp" => "WebP", "image/gif" => "GIF"
  }.freeze
  ImageAttachment::CONTENT_TYPES = ImageAttachment::TYPE_NAMES.keys.freeze
  ImageAttachment::MAX_BYTE_SIZE = 5 * 1024 * 1024
  ImageAttachment::TYPES_LABEL =
    "#{ImageAttachment::TYPE_NAMES.values[0...-1].join(", ")} or #{ImageAttachment::TYPE_NAMES.values.last}".freeze
  ImageAttachment::MAX_SIZE_LABEL = "#{ImageAttachment::MAX_BYTE_SIZE / (1024 * 1024)} MB".freeze
end
