require "rails_helper"

RSpec.describe "Database of the test environment" do
  def database(env)
    stub_const("ENV", ENV.to_h.except("E2E_SERVER").merge(env))
    Rails.application.config_for(:database, env: "test")[:database]
  end

  it "belongs to RSpec by default" do
    expect(database({})).to eq("sztruksowa_test")
  end

  it "is a separate one on the E2E server" do
    expect(database("E2E_SERVER" => "1")).to eq("sztruksowa_e2e")
  end
end
