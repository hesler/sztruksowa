module Notes
  # Port for storing notes. A duck type: implementations do not include this
  # module, they pass the "a note repository" shared examples.
  #
  #   find(id)  -> Note
  #     A fresh copy on every call.
  #   add(note, upload: nil)  -> Note
  #     Stores a new note and returns it with its id and created_at.
  #   update(note, upload: nil)
  #     Stores title, body and the image state. The return value is not used.
  #   remove(id)
  #     Deletes the note and its image. The return value is not used.
  #
  # find, update and remove raise NoteNotFound for an unknown id.
  #
  # +upload+ holds the file described by note.image and responds to io, filename,
  # content_type and byte_size; pass it whenever the image is new. update stores
  # the upload when there is one, discards the stored image when note.image is
  # nil, and otherwise leaves it as it is.
  module NoteRepository
  end
end
