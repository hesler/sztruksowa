require "rails_helper"

RSpec.describe Notes::NoteListComponent, type: :component do
  def note(id, title)
    Notes::NoteSummary.new(id: id, title: title, body: "", image_url_params: nil)
  end

  # The empty state is always there and CSS shows it only while it is alone, so
  # that streams can add and remove cards without touching it.
  it "has only the empty state without notes" do
    html = render_inline(described_class.new(notes: []))

    children = html.at_css("div#notes").element_children
    expect(children.map(&:name)).to eq([ "p" ])
    expect(children.first.text.strip).to eq("No notes yet. Add your first one with the form above.")
    expect(children.first["class"].split).to include("hidden", "only:block")
  end

  it "lists a card per note in the given order" do
    html = render_inline(described_class.new(notes: [ note(2, "Second"), note(1, "First") ]))

    expect(html.css("div#notes > turbo-frame").map { |frame| frame["id"] }).to eq(%w[note_2 note_1])
  end
end
