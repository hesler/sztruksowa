require "rails_helper"

RSpec.describe Shared::DomainError do
  it "carries an errors hash and describes it in the message" do
    error = described_class.new(errors: { title: [ "is required" ] })

    expect(error.errors).to eq(title: [ "is required" ])
    expect(error.message).to include("title", "is required")
  end

  it "accepts a plain message without errors" do
    error = described_class.new("not found")

    expect(error.message).to eq("not found")
    expect(error.errors).to eq({})
  end

  it "is a StandardError, so subclasses can be rescued together" do
    expect(described_class.ancestors).to include(StandardError)
  end
end
