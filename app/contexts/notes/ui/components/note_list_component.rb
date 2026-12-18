module Notes
  # All notes, or the empty state. Streams add cards to and remove them from this
  # element, and CSS shows the empty state while no card is next to it.
  class NoteListComponent < ViewComponent::Base
    DOM_ID = "notes"

    def initialize(notes:)
      @notes = notes
    end
  end
end
