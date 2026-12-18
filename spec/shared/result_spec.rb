require "rails_helper"

RSpec.describe Shared::Result do
  describe ".success" do
    subject(:result) { described_class.success(42) }

    it "is a success without errors" do
      expect(result).to be_success
      expect(result).not_to be_failure
      expect(result.errors).to eq({})
    end

    it "unwraps to its value" do
      expect(result.value!).to eq(42)
    end

    it "may carry no value" do
      expect(described_class.success.value!).to be_nil
    end
  end

  describe ".failure" do
    subject(:result) { described_class.failure(title: [ "is required" ]) }

    it "is a failure carrying the errors per attribute" do
      expect(result).to be_failure
      expect(result).not_to be_success
      expect(result.errors).to eq(title: [ "is required" ])
    end

    it "refuses to unwrap, naming the errors" do
      expect { result.value! }.to raise_error(Shared::Result::UnwrapError, /is required/)
    end

    it "requires at least one error" do
      expect { described_class.failure({}) }.to raise_error(ArgumentError)
    end
  end
end
