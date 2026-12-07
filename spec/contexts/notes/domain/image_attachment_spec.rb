require "spec_helper"
require "support/domain"

RSpec.describe Notes::ImageAttachment do
  def attachment(content_type: "image/png", byte_size: 1024)
    described_class.new(filename: "photo.png", content_type: content_type, byte_size: byte_size)
  end

  def errors_for(**attributes)
    attachment(**attributes)
    nil
  rescue Notes::InvalidNote => e
    e.errors
  end

  let(:limit) { 5 * 1024 * 1024 }

  %w[image/jpeg image/png image/webp image/gif].each do |content_type|
    it "accepts #{content_type}" do
      expect(attachment(content_type: content_type).content_type).to eq(content_type)
    end
  end

  it "describes the file" do
    expect(attachment.to_h).to eq(filename: "photo.png", content_type: "image/png", byte_size: 1024)
  end

  it "rejects an unsupported type, naming the accepted ones" do
    expect(errors_for(content_type: "application/pdf"))
      .to eq(image: [ "must be a JPEG, PNG, WebP or GIF image" ])
  end

  it "accepts exactly 5 MB" do
    expect(attachment(byte_size: limit).byte_size).to eq(limit)
  end

  it "rejects 5 MB and one byte, naming the limit" do
    expect(errors_for(byte_size: limit + 1)).to eq(image: [ "is too large (maximum is 5 MB)" ])
  end

  it "reports both problems at once" do
    expect(errors_for(content_type: "text/plain", byte_size: limit + 1)[:image].size).to eq(2)
  end

  it "cannot be copied into an invalid state" do
    expect { attachment.with(content_type: "text/plain") }.to raise_error(Notes::InvalidNote)
  end
end
