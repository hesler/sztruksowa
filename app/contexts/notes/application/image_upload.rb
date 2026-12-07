module Notes
  # An image file on its way into a note. The content type must be the one
  # detected from the file content, not the one the client claims.
  ImageUpload = Data.define(:io, :filename, :content_type, :byte_size) do
    # Raises InvalidNote for a file that a note does not accept.
    def to_attachment
      ImageAttachment.new(filename: filename, content_type: content_type, byte_size: byte_size)
    end
  end
end
