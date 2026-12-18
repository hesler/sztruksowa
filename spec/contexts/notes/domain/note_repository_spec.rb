require "spec_helper"
require "support/domain"
require "support/in_memory_note_repository"
require "support/note_repository_examples"

RSpec.describe InMemoryNoteRepository do
  subject(:repository) { described_class.new }

  it_behaves_like "a note repository"
end
