module Notes
  # One note in the list, inside the turbo frame that editing replaces. With
  # +frame: false+ only the card is rendered, to update a card where it is shown.
  class NoteCardComponent < ViewComponent::Base
    include Turbo::FramesHelper

    # The frame of a note. It holds either the card or the edit form.
    def self.frame_id(note_id) = "note_#{note_id}"

    def self.card_id(note_id) = "#{frame_id(note_id)}_card"

    # +note+ is a NoteSummary or a NoteDetail.
    def initialize(note:, frame: true)
      @note = note
      @frame = frame
    end
  end
end
