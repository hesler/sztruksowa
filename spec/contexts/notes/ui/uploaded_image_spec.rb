require "rails_helper"
require "support/image_bytes"

RSpec.describe Notes::UploadedImage do
  include ImageBytes

  def build(filename, content_type, **options)
    file = uploaded_file(filename, content_type, **options)
    described_class.to_upload(ActionDispatch::Http::UploadedFile.new(
      tempfile: file.tempfile, filename: file.original_filename, type: file.content_type
    ))
  end

  %w[image/jpeg image/png image/webp image/gif application/pdf].each do |content_type|
    it "detects #{content_type} from the content" do
      expect(build("file", content_type, claimed: "application/octet-stream").content_type).to eq(content_type)
    end
  end

  it "trusts neither the file name nor the type the client claims" do
    upload = build("photo.png", "text/plain", claimed: "image/png")

    expect(upload.content_type).to eq("application/octet-stream")
  end

  it "describes the file and hands over its bytes" do
    upload = build("milk.png", "image/png", size: 100)

    expect(upload).to have_attributes(filename: "milk.png", byte_size: 100)
    upload.io.rewind
    expect(upload.io.read.bytesize).to eq(100)
  end

  it "is nil without a file" do
    expect(described_class.to_upload(nil)).to be_nil
    expect(described_class.to_upload("")).to be_nil
    expect(described_class.to_upload("photo.png")).to be_nil
  end
end
