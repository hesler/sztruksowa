module Notes
  module Commands
    # +remove_image+ also takes the value of a ticked checkbox, "1".
    UpdateNote = Data.define(:id, :title, :body, :image, :remove_image) do
      def initialize(id:, title:, body:, image: nil, remove_image: false)
        super(
          id: NoteId.parse(id), title: title, body: body, image: image,
          remove_image: [ true, "1" ].include?(remove_image)
        )
      end
    end
  end
end
