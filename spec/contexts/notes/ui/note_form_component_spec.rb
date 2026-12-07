require "rails_helper"

RSpec.describe Notes::NoteFormComponent, type: :component do
  describe "for a new note" do
    subject(:html) { render_inline(described_class.new) }

    it "submits to the notes in the new_note frame" do
      form = html.at_css("turbo-frame#new_note form")

      expect(form["action"]).to eq("/notes")
      expect(form["enctype"]).to eq("multipart/form-data")
    end

    it "has fields for the title, the body and an image" do
      expect(html.at_css("input[type=text][name='note[title]']")).to be_present
      expect(html.at_css("textarea[name='note[body]']")).to be_present
      expect(html.at_css("input[type=file][name='note[image]']")["accept"])
        .to eq("image/jpeg,image/png,image/webp,image/gif")
    end

    it "describes the accepted files with the limits of the domain" do
      stub_const("Notes::ImageAttachment::TYPES_LABEL", "BMP or TIFF")
      stub_const("Notes::ImageAttachment::MAX_SIZE_LABEL", "7 MB")

      expect(html.at_css("#new_note_image_hint").text.strip).to eq("BMP or TIFF, up to 7 MB.")
      expect(html.at_css("[data-notes--image-preview-target=warning]").text.strip)
        .to eq("This file is larger than 7 MB and will be rejected.")
    end

    it "offers neither removing an image nor cancelling" do
      expect(html.css("input[name='note[remove_image]'], a")).to be_empty
    end
  end

  describe "for an existing note" do
    let(:image_url_params) { { signed_id: "abc", filename: "milk.png" } }

    def render_edit(**options)
      render_inline(described_class.new(note_id: 7, title: "Buy milk", body: "2 liters", **options))
    end

    it "updates the note in its frame, filled with its texts" do
      html = render_edit
      form = html.at_css("turbo-frame#note_7 form")

      expect(form["action"]).to eq("/notes/7")
      expect(form.at_css("input[name=_method]")["value"]).to eq("patch")
      expect(form.at_css("input[name='note[title]']")["value"]).to eq("Buy milk")
      expect(form.at_css("textarea").text.strip).to eq("2 liters")
    end

    it "has field ids of its own, so that several forms can be open" do
      expect(render_edit.at_css("input[name='note[title]']")["id"]).to eq("note_7_note_title")
    end

    it "cancels by showing the note again" do
      expect(render_edit.at_css("a[href='/notes/7']").text.strip).to eq("Cancel")
    end

    it "offers to remove the image only when there is one" do
      expect(render_edit.css("input[name='note[remove_image]']")).to be_empty

      checkbox = render_edit(image_url_params: image_url_params).at_css("input[type=checkbox][name='note[remove_image]']")
      expect(checkbox["value"]).to eq("1")
      expect(checkbox["checked"]).to be_nil
    end

    it "keeps the remove choice" do
      html = render_edit(image_url_params: image_url_params, remove_image: true)

      expect(html.at_css("input[type=checkbox]")["checked"]).to eq("checked")
    end
  end

  describe "with errors" do
    subject(:html) do
      render_inline(described_class.new(
        title: "x" * 121, body: "2 liters",
        errors: { title: [ "is too long (maximum is 120 characters)" ], image: [ "is too large (maximum is 5 MB)" ] }
      ))
    end

    it "explains them next to the fields" do
      expect(html.at_css("#new_note_title_error").text.strip).to eq("Title is too long (maximum is 120 characters)")
      expect(html.at_css("#new_note_image_error").text.strip).to eq("Image is too large (maximum is 5 MB)")
    end

    it "keeps what the person typed" do
      expect(html.at_css("input[name='note[title]']")["value"]).to eq("x" * 121)
      expect(html.at_css("textarea").text.strip).to eq("2 liters")
    end
  end
end
