module Notes
  # Shows changes to notes in every open list. Notes::Registration subscribes it
  # to the note events; the composition root calls that unit.
  class BroadcastNoteChanges
    STREAM = "notes"

    def initialize(queries:)
      @queries = queries
    end

    # The tab that created the note also gets this card in its response. Turbo's
    # prepend drops the element with the same id first, so it stays one card.
    def created(event)
      with_note(event.id) do |note|
        Turbo::StreamsChannel.broadcast_prepend_to(
          STREAM, target: NoteListComponent::DOM_ID, html: render(NoteCardComponent.new(note: note))
        )
      end
    end

    # Replaces the card, not its frame, so a tab that is editing the note keeps
    # its form.
    def updated(event)
      with_note(event.id) do |note|
        Turbo::StreamsChannel.broadcast_replace_to(
          STREAM, target: NoteCardComponent.card_id(note.id),
          html: render(NoteCardComponent.new(note: note, frame: false))
        )
      end
    end

    def deleted(event)
      Turbo::StreamsChannel.broadcast_remove_to(STREAM, target: NoteCardComponent.frame_id(event.id))
    end

    private

    # Skips a note deleted since the event; its removal is broadcast separately.
    def with_note(id)
      note = @queries.call(Queries::GetNote.new(id: id))
    rescue NoteNotFound
      nil
    else
      yield note
    end

    def render(component)
      ::ApplicationController.render(component, layout: false)
    end
  end
end
