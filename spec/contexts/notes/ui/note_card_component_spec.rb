require "rails_helper"

RSpec.describe Notes::NoteCardComponent, type: :component do
  def note(**changes)
    attributes = { id: 7, title: "Buy milk", body: "2 liters", image_url_params: nil }
    Notes::NoteSummary.new(**attributes.merge(changes))
  end

  it "shows the texts inside the frame of the note" do
    html = render_inline(described_class.new(note: note))

    expect(html.at_css("turbo-frame#note_7 > article#note_7_card h2").text.strip).to eq("Buy milk")
    expect(html.at_css("article p").text).to eq("2 liters")
  end

  it "offers to edit and delete the note" do
    html = render_inline(described_class.new(note: note))

    expect(html.at_css("a[href='/notes/7/edit']").text.strip).to eq("Edit")
    expect(html.at_css("form[action='/notes/7'] input[name=_method]")["value"]).to eq("delete")
  end

  it "shows the image of a note that has one" do
    html = render_inline(described_class.new(note: note(image_url_params: { signed_id: "abc", filename: "milk.png" })))

    expect(html.at_css("img")["src"]).to eq("/rails/active_storage/blobs/redirect/abc/milk.png")
    expect(html.at_css("img")["alt"]).to eq("Image of Buy milk")
  end

  it "has no image element without an image" do
    expect(render_inline(described_class.new(note: note)).css("img")).to be_empty
  end

  it "escapes what the person typed" do
    html = render_inline(described_class.new(note: note(title: "<script>x</script>", body: "<b>bold</b>")))

    expect(html.css("script, b")).to be_empty
    expect(html.at_css("article p").text).to eq("<b>bold</b>")
  end

  it "can be rendered without the frame, to replace only the card" do
    html = render_inline(described_class.new(note: note, frame: false))

    expect(html.css("turbo-frame")).to be_empty
    expect(html.at_css("article#note_7_card")).to be_present
  end
end
