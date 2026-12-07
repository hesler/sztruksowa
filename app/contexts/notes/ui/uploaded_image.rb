module Notes
  # Turns a submitted file into an ImageUpload.
  module UploadedImage
    # Returns nil for anything but a file, such as an empty file field.
    def self.to_upload(value)
      return unless value.is_a?(ActionDispatch::Http::UploadedFile)

      # Detected from the content alone. Given the name too, Marcel would fall
      # back to its extension and accept a text file called photo.png.
      ImageUpload.new(
        io: value.tempfile, filename: value.original_filename,
        content_type: Marcel::MimeType.for(value.tempfile), byte_size: value.size
      )
    end
  end
end
