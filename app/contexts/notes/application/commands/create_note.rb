module Notes
  module Commands
    CreateNote = Data.define(:title, :body, :image) do
      def initialize(title:, body:, image: nil)
        super
      end
    end
  end
end
