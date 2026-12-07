module Notes
  # Port for storing notes. A duck type: implementations do not include this
  # module, they pass the "a note repository" shared examples.
  #
  #   find(id)  -> Note
  #     A fresh copy on every call.
  #   add(note, upload: nil)  -> Note
  #     Stores a new note and returns it with its id and created_at.
  #   update(note, upload: nil, remove_image: false)
  #     Stores title and body. The return value is not used.
  #   remove(id)
  #     Deletes the note and its image. The return value is not used.
  #
  # find, update and remove raise NoteNotFound for an unknown id.
  #
  # The stored image changes only through the keyword arguments. +upload+ holds
  # the file described by note.image and responds to io, filename, content_type
  # and byte_size; pass it whenever the image is new. +remove_image+ discards
  # the stored image and is ignored when there is an upload.
  module NoteRepository
  end
end
