module Notes
  # The form of a new note, or of an existing one when +note_id+ is given, inside
  # the turbo frame that its submission replaces.
  class NoteFormComponent < ViewComponent::Base
    include Turbo::FramesHelper

    NEW_FRAME_ID = "new_note"

    # +errors+ are those of a failed command: { attribute => [messages] }.
    def initialize(note_id: nil, title: "", body: "", errors: {}, image_url_params: nil, remove_image: false)
      @note_id = note_id
      @title = title
      @body = body
      @errors = errors
      @image_url_params = image_url_params
      @remove_image = remove_image
    end

    private

    def editing?
      !@note_id.nil?
    end

    def frame_id
      editing? ? NoteCardComponent.frame_id(@note_id) : NEW_FRAME_ID
    end

    # The namespace keeps field ids unique while several forms are open.
    def form_options
      {
        scope: :note, multipart: true, class: "space-y-gutter rounded-card border border-line bg-card p-card",
        namespace: editing? ? NoteCardComponent.frame_id(@note_id) : "new",
        url: editing? ? note_path(@note_id) : notes_path,
        method: editing? ? :patch : :post
      }
    end

    def errors_for(attribute)
      @errors.fetch(attribute, [])
    end
  end
end
