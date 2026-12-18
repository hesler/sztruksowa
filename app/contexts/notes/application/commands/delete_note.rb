module Notes
  module Commands
    DeleteNote = Data.define(:id) do
      def initialize(id:)
        super(id: NoteId.parse(id))
      end
    end
  end
end
