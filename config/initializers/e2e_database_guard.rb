# Playwright's db:test:prepare empties the database of the E2E server, and a
# DATABASE_URL that names a database overrides config/database.yml. Stop while
# booting, before anything connects.
require "active_record/database_configurations"

module E2eDatabaseGuard
  DATABASE = "sztruksowa_e2e"

  def self.check!(database_configuration)
    database = ActiveRecord::DatabaseConfigurations.new(database_configuration)
      .configs_for(env_name: "test", name: "primary").database
    return if database == DATABASE

    raise "The E2E server must use the database #{DATABASE}, not #{database}. " \
          "Remove the database name from DATABASE_URL."
  end
end

if Rails.env.test? && ENV["E2E_SERVER"] == "1"
  E2eDatabaseGuard.check!(Rails.application.config.database_configuration)
end
