module Notes
  # Reads a note id as it arrives from a request. Anything but digits becomes
  # nil, which no note has, so it is reported as not found.
  module NoteId
    def self.parse(value)
      digits = value.to_s
      digits.to_i if digits.match?(/\A\d+\z/)
    end
  end
end
