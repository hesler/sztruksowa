require "spec_helper"
require "support/domain"

RSpec.describe Notes::Note do
  def image(filename = "photo.png")
    Notes::ImageAttachment.new(filename: filename, content_type: "image/png", byte_size: 1024)
  end

  def create(title: "Buy milk", body: "2 liters", image: nil)
    described_class.create(title: title, body: body, image: image)
  end

  def errors_from
    yield
    nil
  rescue Notes::InvalidNote => e
    e.errors
  end

  let(:title_required) { { title: [ "is required" ] } }
  let(:title_too_long) { { title: [ "is too long (maximum is 120 characters)" ] } }
  let(:body_too_long) { { body: [ "is too long (maximum is 10000 characters)" ] } }

  describe ".create" do
    it "builds an unsaved note from a title and a body" do
      expect(create).to have_attributes(
        id: nil, created_at: nil, title: "Buy milk", body: "2 liters", image: nil
      )
    end

    it "keeps the image" do
      expect(create(image: image).image).to eq(image)
    end

    it "treats a missing body as empty" do
      expect(create(body: nil).body).to eq("")
    end

    [ nil, "", "   ", " 　" ].each do |title|
      it "requires a title (#{title.inspect})" do
        expect(errors_from { create(title: title) }).to eq(title_required)
      end
    end

    it "strips surrounding whitespace from the title" do
      expect(create(title: " \t Buy  milk \n ").title).to eq("Buy  milk")
    end

    it "accepts a title of 120 characters, counted after stripping" do
      expect(create(title: "  #{"ż" * 120}  ").title).to eq("ż" * 120)
    end

    it "rejects a title of 121 characters" do
      expect(errors_from { create(title: "a" * 121) }).to eq(title_too_long)
    end

    it "accepts a body of 10000 characters" do
      expect(create(body: "a" * 10_000).body.length).to eq(10_000)
    end

    it "rejects a body of 10001 characters" do
      expect(errors_from { create(body: "a" * 10_001) }).to eq(body_too_long)
    end

    it "reports the title and body problems together" do
      expect(errors_from { create(title: "", body: "a" * 10_001) })
        .to eq(title_required.merge(body_too_long))
    end
  end

  describe ".restore" do
    it "rebuilds a stored note as it is" do
      created_at = Time.now
      note = described_class.restore(id: 7, title: "Stored", body: "", image: image, created_at: created_at)

      expect(note).to have_attributes(id: 7, title: "Stored", body: "", image: image, created_at: created_at)
    end
  end

  it "cannot be built around the rules with new" do
    expect { described_class.new }.to raise_error(NoMethodError)
  end

  describe "#rename" do
    it "changes the title, stripped" do
      note = create
      note.rename("  Buy oat milk ")

      expect(note.title).to eq("Buy oat milk")
    end

    it "keeps the old title when the new one is invalid" do
      note = create

      expect(errors_from { note.rename(" ") }).to eq(title_required)
      expect(errors_from { note.rename("a" * 121) }).to eq(title_too_long)
      expect(note.title).to eq("Buy milk")
    end
  end

  describe "#rewrite" do
    it "changes the body" do
      note = create
      note.rewrite("1 liter")

      expect(note.body).to eq("1 liter")
    end

    it "keeps the old body when the new one is too long" do
      note = create

      expect(errors_from { note.rewrite("a" * 10_001) }).to eq(body_too_long)
      expect(note.body).to eq("2 liters")
    end
  end

  describe "#revise" do
    it "changes the title and the body" do
      note = create
      note.revise(title: " Shopping ", body: "milk")

      expect(note).to have_attributes(title: "Shopping", body: "milk")
    end

    it "reports every problem and changes nothing" do
      note = create

      expect(errors_from { note.revise(title: "", body: "a" * 10_001) })
        .to eq(title_required.merge(body_too_long))
      expect(note).to have_attributes(title: "Buy milk", body: "2 liters")
    end
  end

  describe "images" do
    it "attaches an image" do
      note = create
      note.attach_image(image)

      expect(note.image).to eq(image)
    end

    it "replaces the previous image" do
      note = create(image: image("old.png"))
      note.attach_image(image("new.png"))

      expect(note.image.filename).to eq("new.png")
    end

    it "removes the image" do
      note = create(image: image)
      note.remove_image

      expect(note.image).to be_nil
    end
  end
end
