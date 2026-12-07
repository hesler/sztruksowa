module Notes
  class NotesController < ::ApplicationController
    rescue_from NoteNotFound, with: :note_not_found

    def index
      @notes = Shared::Buses.query.call(Queries::ListNotes.new)
    end

    # The card of one note. Cancelling an edit loads it into the note's frame.
    def show
      @note = find_note(params[:id])
    end

    def new
      @form = NoteFormComponent.new
    end

    def edit
      note = find_note(params[:id])
      @form = NoteFormComponent.new(
        note_id: note.id, title: note.title, body: note.body, image_url_params: note.image_url_params
      )
    end

    def create
      input = note_input
      result = Shared::Buses.command.call(Commands::CreateNote.new(**input.except(:remove_image)))

      if result.success?
        @note = find_note(result.value)
        stream_or_redirect
      else
        @form = NoteFormComponent.new(**input.slice(:title, :body), errors: result.errors)
        render :new, status: :unprocessable_content, formats: :html
      end
    end

    def update
      input = note_input
      command = Commands::UpdateNote.new(id: params[:id], **input)
      result = Shared::Buses.command.call(command)
      @note = find_note(command.id)

      if result.success?
        stream_or_redirect
      else
        @form = NoteFormComponent.new(
          note_id: @note.id, **input.slice(:title, :body), errors: result.errors,
          image_url_params: @note.image_url_params, remove_image: command.remove_image
        )
        render :edit, status: :unprocessable_content, formats: :html
      end
    end

    def destroy
      @note_id = Shared::Buses.command.call(Commands::DeleteNote.new(id: params[:id])).value!
      stream_or_redirect
    end

    private

    def find_note(id)
      Shared::Buses.query.call(Queries::GetNote.new(id: id))
    end

    # The submitted attributes. A value of an unexpected kind counts as missing.
    def note_input
      attributes = params.expect(note: %i[title body image remove_image])

      {
        title: text(attributes[:title]), body: text(attributes[:body]),
        image: UploadedImage.to_upload(attributes[:image]), remove_image: attributes[:remove_image]
      }
    end

    def text(value)
      value.is_a?(String) ? value : ""
    end

    def stream_or_redirect
      respond_to do |format|
        # First, so that a client without a preference gets the redirect.
        format.html { redirect_to root_path, status: :see_other }
        format.turbo_stream
      end
    end

    def note_not_found
      render :not_found, status: :not_found, formats: :html
    end
  end
end
