require "stringio"

# Files for upload specs. Only the leading bytes matter to type detection.
module ImageBytes
  SIGNATURES = {
    "image/png" => "\x89PNG\r\n\x1A\n\x00\x00\x00\rIHDR".b,
    "image/jpeg" => "\xFF\xD8\xFF\xE0".b,
    "image/gif" => "GIF89a".b,
    "image/webp" => "RIFF\x00\x00\x00\x00WEBPVP8 ".b,
    "application/pdf" => "%PDF-1.7\n".b,
    "text/plain" => "just some text\n".b
  }.freeze

  def self.of(content_type, size: 64)
    SIGNATURES.fetch(content_type).ljust(size, "\x00".b)
  end

  # A file as a browser submits it. +claimed+ is the type the client states.
  def uploaded_file(filename, content_type, size: 64, claimed: content_type)
    Rack::Test::UploadedFile.new(
      StringIO.new(ImageBytes.of(content_type, size: size)), claimed, true, original_filename: filename
    )
  end
end
