require "rails_helper"

RSpec.describe Shared::FormFieldComponent, type: :component do
  def render_field(**options)
    form = ActionView::Helpers::FormBuilder.new(:note, nil, vc_test_controller.view_context, { namespace: "new" })
    render_inline(described_class.new(form: form, attribute: :title, label: "Title", **options))
  end

  it "labels the control" do
    html = render_field(value: "Buy milk")

    expect(html.at_css("label")["for"]).to eq("new_note_title")
    expect(html.at_css("input#new_note_title")["name"]).to eq("note[title]")
    expect(html.at_css("input")["value"]).to eq("Buy milk")
    expect(html.at_css("input")["aria-invalid"]).to be_nil
    expect(html.at_css("input")["aria-describedby"]).to be_nil
  end

  it "renders other kinds of controls" do
    expect(render_field(as: :text_area, value: "2 liters").at_css("textarea").text.strip).to eq("2 liters")
  end

  it "shows the errors and ties them to the control" do
    html = render_field(errors: [ "is required" ])

    expect(html.at_css("#new_note_title_error").text.strip).to eq("Title is required")
    expect(html.at_css("input")["aria-invalid"]).to eq("true")
    expect(html.at_css("input")["aria-describedby"]).to eq("new_note_title_error")
  end

  it "shows a hint and ties it to the control" do
    html = render_field(hint: "Up to 120 characters")

    expect(html.at_css("#new_note_title_hint").text.strip).to eq("Up to 120 characters")
    expect(html.at_css("input")["aria-describedby"]).to eq("new_note_title_hint")
  end
end
