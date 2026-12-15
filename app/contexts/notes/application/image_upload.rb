module Notes
  # An image file on its way into a note. The content type must be the one
  # detected from the file content, not the one the client claims.
  ImageUpload = Data.define(:io, :filename, :content_type, :byte_size) do
    # The client chooses the file name. It ends the address of the image, so it
    # must not be blank, and the database stores it, so it must be clean text.
    def initialize(io:, filename:, content_type:, byte_size:)
      filename = filename.to_s.scrub.delete("\u0000")
      filename = "image" if filename.strip.empty?
      super
    end

    # Raises InvalidNote for a file that a note does not accept.
    def to_attachment
      ImageAttachment.new(filename: filename, content_type: content_type, byte_size: byte_size)
    end
  end
end
