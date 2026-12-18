require "spec_helper"
require "support/domain"

RSpec.describe Notes::NoteNotFound do
  it "is a domain error naming the missing note" do
    error = described_class.new(7)

    expect(error).to be_a(Shared::DomainError)
    expect(error.message).to eq("note 7 was not found")
  end
end
