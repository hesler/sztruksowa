require "rails_helper"

RSpec.describe "Action Cable adapter in the test environment" do
  def adapter(env)
    stub_const("ENV", ENV.to_h.except("E2E_SERVER").merge(env))
    Rails.application.config_for(:cable, env: "test")[:adapter]
  end

  it "collects broadcasts for specs to assert on" do
    expect(adapter({})).to eq("test")
  end

  it "delivers broadcasts to browsers on the E2E server" do
    expect(adapter("E2E_SERVER" => "1")).to eq("async")
  end
end
