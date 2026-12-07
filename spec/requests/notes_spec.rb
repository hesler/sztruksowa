require "rails_helper"
require "support/image_bytes"

RSpec.describe "Notes", type: :request do
  include ImageBytes
  include ActiveJob::TestHelper

  let(:turbo) { { "Accept" => "text/vnd.turbo-stream.html, text/html, application/xhtml+xml" } }
  let(:turbo_only) { { "Accept" => "text/vnd.turbo-stream.html" } }
  let(:page) { Nokogiri::HTML5(response.body) }

  def create_note(title: "Buy milk", body: "2 liters", image: nil)
    upload = image && Notes::ImageUpload.new(
      io: StringIO.new(ImageBytes.of("image/png")), filename: image, content_type: "image/png", byte_size: 64
    )
    Shared::Buses.command.call(Notes::Commands::CreateNote.new(title: title, body: body, image: upload)).value!
  end

  def notes
    Shared::Buses.query.call(Notes::Queries::ListNotes.new)
  end

  def note(id)
    Shared::Buses.query.call(Notes::Queries::GetNote.new(id: id))
  end

  def streams
    Nokogiri::HTML5.fragment(response.body).css("turbo-stream").map { |stream| [ stream["action"], stream["target"] ] }
  end

  def error_messages
    page.css("[id$=_error]").map { |element| element.text.strip }
  end

  describe "the home page" do
    it "shows the newest note first, each with its title and body" do
      create_note(title: "First", body: "one")
      create_note(title: "Second", body: "two")

      get "/"

      expect(response).to have_http_status(:ok)
      expect(page.css("#notes article h2").map { |title| title.text.strip }).to eq(%w[Second First])
      expect(page.css("#notes article p").map(&:text)).to eq(%w[two one])
    end

    it "shows the empty state and a form to create a note" do
      get "/"

      expect(page.at_css("#notes").element_children.map(&:name)).to eq([ "p" ])
      expect(page.at_css("turbo-frame#new_note form[action='/notes']")).to be_present
    end

    it "subscribes to changes made elsewhere" do
      get "/"

      source = page.at_css("turbo-cable-stream-source")
      expect(Turbo::StreamsChannel.verified_stream_name(source["signed-stream-name"])).to eq("notes")
    end

    it "is also at /notes" do
      get "/notes"

      expect(page.at_css("#notes")).to be_present
    end
  end

  describe "showing one note" do
    it "returns the card in its frame, which cancelling an edit uses" do
      id = create_note

      get "/notes/#{id}", headers: { "Turbo-Frame" => "note_#{id}" }

      expect(page.at_css("turbo-frame#note_#{id} article h2").text.strip).to eq("Buy milk")
    end
  end

  describe "the image preview" do
    it "is wired to the image field of the form" do
      get "/"

      preview = page.at_css("[data-controller='notes--image-preview']")
      expect(preview["data-notes--image-preview-max-bytes-value"]).to eq((5 * 1024 * 1024).to_s)
      expect(preview.at_css("input[type=file]")["data-notes--image-preview-target"]).to eq("input")
      expect(preview.at_css("input[type=file]")["data-action"]).to eq("notes--image-preview#show")
      expect(preview.css("[data-notes--image-preview-target]").map { |t| t["data-notes--image-preview-target"] })
        .to contain_exactly("input", "preview", "image", "filename", "warning")
    end

    # eagerLoadControllersFrom turns controllers/notes/image_preview_controller
    # into the identifier notes--image-preview.
    it "is in the importmap and served" do
      get "/"

      imports = JSON.parse(page.at_css("script[type=importmap]").text).fetch("imports")
      path = imports.fetch("controllers/notes/image_preview_controller")

      get path
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("export default class")
    end
  end

  describe "the new note form" do
    it "is in the new_note frame" do
      get "/notes/new"

      expect(page.at_css("turbo-frame#new_note form")).to be_present
    end
  end

  describe "creating a note" do
    def submit(headers: turbo, **attributes)
      post "/notes", params: { note: { title: "Buy milk", body: "2 liters" }.merge(attributes) }, headers: headers
    end

    it "streams the card to the top of the list and clears the form" do
      submit

      expect(response.media_type).to eq("text/vnd.turbo-stream.html")
      expect(streams).to eq([ [ "prepend", "notes" ], [ "replace", "new_note" ] ])
      fragment = Nokogiri::HTML5.fragment(response.body)
      templates = fragment.css("template").map { |template| Nokogiri::HTML5.fragment(template.inner_html) }
      expect(templates.first.at_css("turbo-frame#note_#{notes.first.id} h2").text.strip).to eq("Buy milk")
      expect(templates.last.at_css("turbo-frame#new_note input[name='note[title]']")["value"]).to be_blank
    end

    # The creating tab receives the card twice, in the response and in the
    # broadcast. Turbo's prepend drops a child with the same id first, so both
    # must prepend the same element to the same list.
    it "sends the creating tab no second card" do
      ActionCable.server.pubsub.clear

      submit

      broadcast = JSON.parse(ActionCable.server.pubsub.broadcasts("notes").sole)
      prepended = [ broadcast, response.body ].map do |html|
        stream = Nokogiri::HTML5.fragment(html).at_css("turbo-stream[action=prepend][target=notes]")
        Nokogiri::HTML5.fragment(stream.at_css("template").inner_html).element_children.map { |child| child["id"] }
      end
      expect(prepended).to eq([ [ "note_#{notes.first.id}" ] ] * 2)
    end

    it "redirects home without Turbo" do
      submit(headers: {})

      expect(response).to redirect_to("/")
      expect(response).to have_http_status(:see_other)
      expect(notes.map(&:title)).to eq([ "Buy milk" ])
    end

    it "strips the whitespace around the title" do
      submit(title: "  Buy milk  ")

      expect(notes.map(&:title)).to eq([ "Buy milk" ])
    end

    it "drops NUL bytes instead of failing" do
      submit(title: "Buy\u0000 milk", body: "2\u0000 liters")

      expect(response).to have_http_status(:ok)
      expect(note(notes.first.id)).to have_attributes(title: "Buy milk", body: "2 liters")
    end

    it "shows the form again with a blank title, keeping what was typed" do
      submit(title: " ", body: "2 liters")

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.media_type).to eq("text/html")
      expect(error_messages).to eq([ "Title is required" ])
      expect(page.at_css("turbo-frame#new_note textarea").text.strip).to eq("2 liters")
      expect(notes).to be_empty
    end

    it "shows the form to a client that accepts only Turbo Streams" do
      submit(headers: turbo_only, title: " ")

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.media_type).to eq("text/html")
      expect(page.at_css("turbo-frame#new_note form")).to be_present
      expect(error_messages).to eq([ "Title is required" ])
    end

    it "explains that the title is too long" do
      submit(title: "a" * 121)

      expect(response).to have_http_status(:unprocessable_content)
      expect(error_messages).to eq([ "Title is too long (maximum is 120 characters)" ])
      expect(notes).to be_empty
    end

    it "explains that the body is too long" do
      submit(body: "a" * 10_001)

      expect(error_messages).to eq([ "Body is too long (maximum is 10000 characters)" ])
      expect(notes).to be_empty
    end

    it "treats values that are not text as missing" do
      submit(title: [ "Buy milk" ])

      expect(response).to have_http_status(:unprocessable_content)
      expect(error_messages).to eq([ "Title is required" ])
    end

    it "rejects a request without note attributes" do
      post "/notes", params: { note: "Buy milk" }, headers: turbo

      expect(response).to have_http_status(:bad_request)
    end

    describe "with an image" do
      it "shows the note with the image" do
        submit(image: uploaded_file("milk.png", "image/png", size: 200 * 1024))

        expect(response).to have_http_status(:ok)
        get "/"
        get page.at_css("#notes img")["src"]
        follow_redirect!
        expect(response.media_type).to eq("image/png")
        expect(response.body.bytesize).to eq(200 * 1024)
      end

      it "accepts an image of exactly 5 MB" do
        submit(image: uploaded_file("big.png", "image/png", size: 5 * 1024 * 1024))

        expect(response).to have_http_status(:ok)
        expect(notes.first.image_url_params).to be_present
      end

      it "creates a note without one when no file is chosen" do
        submit(image: "")

        expect(notes.first.image_url_params).to be_nil
      end

      it "ignores an image that is not a file" do
        submit(image: "photo.png")

        expect(response).to have_http_status(:ok)
        expect(notes.first.image_url_params).to be_nil
      end

      it "lists a note whose image has a blank file name" do
        submit(image: uploaded_file("   ", "image/png"))

        get "/"
        expect(response).to have_http_status(:ok)
        expect(page.at_css("#notes img")["src"]).to end_with("/image")
      end

      {
        "a PDF" => -> { uploaded_file("doc.pdf", "application/pdf") },
        "a PDF that claims to be a PNG" => -> { uploaded_file("doc.png", "application/pdf", claimed: "image/png") },
        "a text file renamed to photo.png" => -> { uploaded_file("photo.png", "text/plain", claimed: "image/png") }
      }.each do |description, file|
        it "rejects #{description}" do
          submit(image: instance_exec(&file))

          expect(response).to have_http_status(:unprocessable_content)
          expect(error_messages).to eq([ "Image must be a JPEG, PNG, WebP or GIF image" ])
          expect(notes).to be_empty
        end
      end

      it "explains the 5 MB limit" do
        submit(image: uploaded_file("huge.jpg", "image/jpeg", size: 6 * 1024 * 1024))

        expect(response).to have_http_status(:unprocessable_content)
        expect(error_messages).to eq([ "Image is too large (maximum is 5 MB)" ])
        expect(notes).to be_empty
      end
    end
  end

  describe "editing a note" do
    let!(:id) { create_note(image: "milk.png") }

    def submit(headers: turbo, **attributes)
      patch "/notes/#{id}",
        params: { note: { title: "Buy oat milk", body: "1 liter" }.merge(attributes) }, headers: headers
    end

    it "opens the form in the frame of the note" do
      get "/notes/#{id}/edit", headers: { "Turbo-Frame" => "note_#{id}" }

      form = page.at_css("turbo-frame#note_#{id} form")
      expect(form.at_css("input[name='note[title]']")["value"]).to eq("Buy milk")
      expect(form.at_css("input[type=checkbox][name='note[remove_image]']")).to be_present
    end

    it "streams the changed card into the same place" do
      submit

      expect(streams).to eq([ [ "replace", "note_#{id}" ] ])
      expect(response.body).to include("Buy oat milk")
      expect(note(id)).to have_attributes(title: "Buy oat milk", body: "1 liter")
    end

    it "redirects home without Turbo" do
      submit(headers: {})

      expect(response).to redirect_to("/")
      expect(response).to have_http_status(:see_other)
    end

    it "keeps the note and shows the form when the title is cleared" do
      submit(title: "")

      expect(response).to have_http_status(:unprocessable_content)
      expect(page.at_css("turbo-frame#note_#{id} #note_#{id}_note_title_error").text.strip).to eq("Title is required")
      expect(page.at_css("textarea").text.strip).to eq("1 liter")
      expect(note(id).title).to eq("Buy milk")
    end

    it "shows the form to a client that accepts only Turbo Streams when the edit fails" do
      submit(headers: turbo_only, title: "")

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.media_type).to eq("text/html")
      expect(page.at_css("turbo-frame#note_#{id} form")).to be_present
      expect(error_messages).to eq([ "Title is required" ])
    end

    it "replaces the image" do
      submit(image: uploaded_file("new.gif", "image/gif"))

      expect(note(id).image_url_params[:filename]).to eq("new.gif")
    end

    it "removes the image" do
      submit(remove_image: "1")

      expect(note(id).image_url_params).to be_nil
    end

    it "keeps the image when the checkbox is not ticked" do
      submit(remove_image: "0")

      expect(note(id).image_url_params[:filename]).to eq("milk.png")
    end

    it "keeps the image when an edit with a new one fails" do
      submit(title: "", image: uploaded_file("new.gif", "image/gif"))

      expect(response).to have_http_status(:unprocessable_content)
      expect(note(id).image_url_params[:filename]).to eq("milk.png")
    end

    it "keeps the choice to remove the image when the edit fails" do
      submit(title: "", remove_image: "1")

      expect(page.at_css("input[type=checkbox]")["checked"]).to eq("checked")
      expect(note(id).image_url_params).to be_present
    end
  end

  describe "deleting a note" do
    let!(:id) { create_note(image: "milk.png") }

    it "streams the removal of the card" do
      delete "/notes/#{id}", headers: turbo

      expect(streams).to eq([ [ "remove", "note_#{id}" ] ])
      expect(notes).to be_empty
    end

    it "redirects home without Turbo" do
      delete "/notes/#{id}"

      expect(response).to redirect_to("/")
      expect(response).to have_http_status(:see_other)
    end

    it "leaves neither the note nor its image reachable" do
      image_path = rails_service_blob_path(note(id).image_url_params)

      perform_enqueued_jobs { delete "/notes/#{id}", headers: turbo }

      get "/notes/#{id}"
      expect(response).to have_http_status(:not_found)
      get image_path
      expect(response).to have_http_status(:not_found)
    end
  end

  describe "a note that does not exist" do
    let!(:id) { create_note }

    [
      [ :get, "/notes/%s" ],
      [ :get, "/notes/%s/edit" ],
      [ :patch, "/notes/%s" ],
      [ :delete, "/notes/%s" ]
    ].each do |verb, path|
      it "is reported as not found for #{verb.upcase} #{path % ':id'}" do
        [ id + 1, "#{id}abc", "9" * 30 ].each do |unknown|
          public_send(verb, path % unknown, params: ({ note: { title: "x" } } if verb == :patch), headers: turbo)

          expect(response).to have_http_status(:not_found)
          expect(page.at_css("h1").text.strip).to eq("Note not found")
        end
        expect(notes.map(&:title)).to eq([ "Buy milk" ])
      end
    end

    # Without the frame Turbo would only report that content is missing.
    it "answers a frame request inside that frame" do
      get "/notes/0/edit", headers: { "Turbo-Frame" => "note_0" }

      expect(response).to have_http_status(:not_found)
      frame = page.at_css("turbo-frame#note_0")
      expect(frame.at_css("h1").text.strip).to eq("Note not found")
      expect(frame.at_css("a[href='/']")["data-turbo-frame"]).to eq("_top")
    end
  end

  describe "with forgery protection, as outside tests" do
    around do |example|
      ActionController::Base.allow_forgery_protection = true
      example.run
    ensure
      ActionController::Base.allow_forgery_protection = false
    end

    it "puts an authenticity token into the forms of the page" do
      create_note

      get "/"

      forms = page.css("form")
      expect(forms.size).to eq(2)
      expect(forms.map { |form| form.at_css("input[name=authenticity_token]")&.[]("value") }).to all(be_present)
    end
  end
end
