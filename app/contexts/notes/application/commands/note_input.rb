module Notes
  module Commands
    # What the handlers that take note content share.
    module NoteInput
      private

      # Adds the broken rules to +errors+ and carries on, so that a form can show
      # the problems of the texts and of the image together.
      def collect_errors(errors)
        yield
      rescue InvalidNote => invalid
        errors.merge!(invalid.errors)
        nil
      end
    end
  end
end
