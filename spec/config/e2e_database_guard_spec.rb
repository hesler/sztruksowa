require "rails_helper"
require "open3"

RSpec.describe "E2E database guard" do
  def check(env)
    stub_const("ENV", ENV.to_h.except("DATABASE_URL", "PRIMARY_DATABASE_URL").merge("E2E_SERVER" => "1", **env))
    E2eDatabaseGuard.check!(Rails.application.config.database_configuration)
  end

  it "accepts the configured E2E database" do
    expect { check({}) }.not_to raise_error
  end

  it "accepts a DATABASE_URL without a database name, as CI uses" do
    expect { check("DATABASE_URL" => "postgres://user:secret@localhost:5432") }.not_to raise_error
  end

  %w[DATABASE_URL PRIMARY_DATABASE_URL].each do |variable|
    it "rejects a #{variable} that names another database, without repeating the password" do
      expect { check(variable => "postgres://user:secret@localhost:5432/someone_elses") }
        .to raise_error(RuntimeError) { |error|
          expect(error.message).to include("someone_elses", "sztruksowa_e2e")
          expect(error.message).not_to include("secret")
        }
    end
  end

  # RSpec has loaded Active Record by now; a booting server or runner has not.
  it "lets a fresh process boot with a DATABASE_URL without a database name" do
    env = { "RAILS_ENV" => "test", "E2E_SERVER" => "1", "DATABASE_URL" => "postgres://localhost:5432" }
    output, status = Open3.capture2e(env, "bin/rails", "runner", "", chdir: Rails.root.to_s)

    expect(status).to be_success, output
  end
end
