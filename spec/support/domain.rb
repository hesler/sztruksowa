# Loads domain code for specs that run without Rails (docs/testing.md).
# When Rails is already booted, its autoloader does the job.
unless defined?(Rails.autoloaders)
  require "zeitwerk"
  require_relative "../../app/shared/domain_error"

  loader = Zeitwerk::Loader.new
  Dir[File.expand_path("../../app/contexts/*", __dir__)].each do |context|
    name = File.basename(context).split("_").map(&:capitalize).join
    namespace = Object.const_defined?(name, false) ? Object.const_get(name) : Object.const_set(name, Module.new)

    [ "domain", "domain/events" ].map { |layer| File.join(context, layer) }
      .select { |dir| Dir.exist?(dir) }
      .each { |dir| loader.push_dir(dir, namespace: namespace) }
  end
  loader.setup
  loader.eager_load
  # Lets Rails manage the same directories if a later spec file boots it.
  loader.unregister
end
