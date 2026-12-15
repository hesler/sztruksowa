require "rails_helper"
require "stringio"

RSpec.describe Notes::ImageUpload do
  def filename_of(filename)
    described_class.new(io: StringIO.new, filename: filename, content_type: "image/png", byte_size: 0).filename
  end

  it "keeps an ordinary file name" do
    expect(filename_of("milk.png")).to eq("milk.png")
  end

  it "drops what the database cannot store" do
    expect(filename_of("mi\u0000lk\xFF.png".dup.force_encoding("UTF-8"))).to eq("milk\u{FFFD}.png")
  end

  # The address of an image ends with its file name, so it cannot be empty.
  [ nil, "", "   ", "\u0000", " \r\n " ].each do |filename|
    it "names a file called #{filename.inspect} image" do
      expect(filename_of(filename)).to eq("image")
    end
  end
end
