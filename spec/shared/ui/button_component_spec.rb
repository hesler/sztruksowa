require "rails_helper"

RSpec.describe Shared::ButtonComponent, type: :component do
  it "renders a button that does not submit unless asked to" do
    button = render_inline(described_class.new) { "Save" }.at_css("button")

    expect(button.text.strip).to eq("Save")
    expect(button["type"]).to eq("button")
    expect(button["class"]).to include("bg-accent")
  end

  it "renders a submit button in the chosen variant" do
    button = render_inline(described_class.new(type: :submit, variant: :secondary)) { "Save" }.at_css("button")

    expect(button["type"]).to eq("submit")
    expect(button["class"]).to include("border-line")
  end

  it "renders a link when it only navigates" do
    link = render_inline(described_class.new(href: "/notes/1/edit", variant: :secondary)) { "Edit" }.at_css("a")

    expect(link["href"]).to eq("/notes/1/edit")
    expect(link.text.strip).to eq("Edit")
  end

  it "renders a form with a button for another HTTP method" do
    html = render_inline(described_class.new(href: "/notes/1", method: :delete, variant: :danger)) { "Delete" }

    expect(html.at_css("form")["action"]).to eq("/notes/1")
    expect(html.at_css("form input[name=_method]")["value"]).to eq("delete")
    expect(html.at_css("form button[type=submit]")["class"]).to include("text-danger")
  end

  it "passes other attributes to the element" do
    link = render_inline(described_class.new(href: "/", data: { turbo_frame: "_top" })) { "Back" }.at_css("a")

    expect(link["data-turbo-frame"]).to eq("_top")
  end

  it "rejects an unknown variant" do
    expect { described_class.new(variant: :loud) }.to raise_error(KeyError)
  end
end
