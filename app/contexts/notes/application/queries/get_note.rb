module Notes
  module Queries
    # One note as NoteDetail. Raises NoteNotFound for an unknown id.
    GetNote = Data.define(:id) do
      def initialize(id:)
        super(id: NoteId.parse(id))
      end
    end
  end
end
