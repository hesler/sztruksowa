# Notes::NoteRepository kept in memory, for specs that need no database.
class InMemoryNoteRepository
  def initialize
    @notes = {}
    @last_id = 0
  end

  def find(id)
    copy(stored(id))
  end

  def add(note, upload: nil)
    @last_id += 1
    @notes[@last_id] = copy(note, id: @last_id, image: upload && note.image, created_at: Time.now)
    find(@last_id)
  end

  def update(note, upload: nil, remove_image: false)
    current = stored(note.id)
    image = if upload
      note.image
    elsif !remove_image
      current.image
    end
    @notes[note.id] = copy(note, image: image, created_at: current.created_at)
  end

  def remove(id)
    stored(id)
    @notes.delete(id)
  end

  private

  def stored(id)
    @notes.fetch(id) { raise Notes::NoteNotFound.new(id) }
  end

  def copy(note, **changes)
    attributes = { id: note.id, title: note.title, body: note.body, image: note.image, created_at: note.created_at }
    Notes::Note.restore(**attributes.merge(changes))
  end
end
