module Notes
  # A short text note with an optional image. Build new notes with .create and
  # stored ones with .restore.
  class Note
    MAX_TITLE_LENGTH = 120
    MAX_BODY_LENGTH = 10_000
    SURROUNDING_SPACE = /\A[[:space:]]+|(?<![[:space:]])[[:space:]]+\z/

    private_class_method :new

    # id and created_at stay nil until a repository stores the note.
    attr_reader :id, :title, :body, :image, :created_at

    def self.create(title:, body:, image: nil)
      note = new(id: nil, title: "", body: "", image: image, created_at: nil)
      note.revise(title: title, body: body)
      note
    end

    # For repositories only: rebuilds a stored note without validating it again.
    def self.restore(id:, title:, body:, image:, created_at:)
      new(id: id, title: title, body: body, image: image, created_at: created_at)
    end

    def initialize(id:, title:, body:, image:, created_at:)
      @id = id
      @title = title
      @body = body
      @image = image
      @created_at = created_at
    end

    def rename(title)
      revise(title: title, body: body)
    end

    def rewrite(body)
      revise(title: title, body: body)
    end

    # Changes title and body together, reporting every problem. Nothing changes
    # unless both are valid.
    def revise(title:, body:)
      title = title.to_s.gsub(SURROUNDING_SPACE, "")
      body = body.to_s
      errors = { title: title_errors(title), body: body_errors(body) }.reject { |_, messages| messages.empty? }
      raise InvalidNote.new(errors: errors) if errors.any?

      @title = title
      @body = body
    end

    def attach_image(image)
      @image = image
    end

    def remove_image
      @image = nil
    end

    private

    def title_errors(title)
      return [ "is required" ] if title.empty?
      return [] if title.length <= MAX_TITLE_LENGTH

      [ "is too long (maximum is #{MAX_TITLE_LENGTH} characters)" ]
    end

    def body_errors(body)
      return [] if body.length <= MAX_BODY_LENGTH

      [ "is too long (maximum is #{MAX_BODY_LENGTH} characters)" ]
    end
  end
end
