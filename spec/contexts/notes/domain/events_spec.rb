require "spec_helper"
require "support/domain"

RSpec.describe "Note domain events" do
  [ Notes::NoteCreated, Notes::NoteUpdated, Notes::NoteDeleted ].each do |event_class|
    it "#{event_class} carries only the id of the note" do
      expect(event_class.new(id: 7).to_h).to eq(id: 7)
    end
  end
end

RSpec.describe Notes::NoteNotFound do
  it "is a domain error naming the missing note" do
    error = described_class.new(7)

    expect(error).to be_a(Shared::DomainError)
    expect(error.message).to eq("note 7 was not found")
  end
end
