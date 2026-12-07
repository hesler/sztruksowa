require "prism"

# Finds constant references that break the layer rules of a context, or reach
# into a context other than through its public/ API. It reads the code, so a
# constant named in a string (constantize, class_name:) goes unnoticed.
class LayerRules
  FRAMEWORK = %w[
    ActionCable ActionController ActionDispatch ActionMailer ActionView ActiveJob ActiveModel
    ActiveRecord ActiveStorage ApplicationController ApplicationRecord Rails Turbo
  ].freeze
  PERSISTENCE = %w[ActiveRecord ActiveStorage ApplicationRecord].freeze
  DELIVERY = %w[ActionCable ActionController ActionDispatch ActionView ApplicationController Turbo].freeze

  FORBIDDEN_FRAMEWORK = {
    "domain" => FRAMEWORK,
    "application" => PERSISTENCE + DELIVERY,
    "public" => PERSISTENCE + DELIVERY,
    "ui" => PERSISTENCE
  }.freeze

  # The layers of its own context that each layer may use. "registration" is the
  # context's registration.rb, which wires all of them together.
  ALLOWED_LAYERS = {
    "domain" => %w[domain],
    "application" => %w[application domain],
    "infrastructure" => %w[infrastructure application domain],
    # ui may read domain constants and errors (docs/architecture/README.md).
    "ui" => %w[ui application domain],
    "public" => %w[public application domain],
    "registration" => %w[registration domain application infrastructure ui public]
  }.freeze

  # The composition root and the routes wire contexts together.
  WIRING = %w[config/initializers/contexts.rb config/routes.rb].freeze

  Definition = Data.define(:name, :context, :layer)
  Reference = Data.define(:name, :scopes, :line)

  def initialize(root)
    @root = Pathname(root)
  end

  def violations
    @root.glob("{app,config,db,lib}/**/*.{rb,rake,erb}").sort.flat_map do |file|
      path = file.relative_path_from(@root).to_s
      context, layer = path.match(%r{\Aapp/contexts/([^/]+)/(?:([^/]+)/|(registration)\.rb\z)})&.captures&.compact

      references(file, path).filter_map do |reference|
        message = violation(reference, path, context&.camelize, layer)
        "#{path}:#{reference.line}: #{message}" if message
      end
    end
  end

  private

  def violation(reference, path, context, layer)
    target = resolve(reference)

    if target.nil?
      framework = reference.name.split("::").first
      "#{layer}/ must not use #{reference.name}" if FORBIDDEN_FRAMEWORK.fetch(layer, []).include?(framework)
    elsif target.context != context
      return if target.layer == "public" || WIRING.include?(path)

      "only #{target.context}'s public/ may be used from outside, not #{target.name}"
    elsif !ALLOWED_LAYERS.fetch(layer, []).include?(target.layer)
      source = layer == "registration" ? path : "#{layer}/"
      "#{source} must not use #{target.name}"
    end
  end

  # The context constant a reference points to, searching like Ruby does from
  # the innermost scope outwards. A match must include at least the first part
  # of the referenced name, so a scope never matches on its own.
  def resolve(reference)
    reference.scopes.each do |scope|
      outer = scope.split("::")
      parts = outer + reference.name.split("::")
      parts.size.downto(outer.size + 1) do |length|
        definition = definitions[parts.first(length).join("::")]
        return definition if definition
      end
    end
    nil
  end

  # Every constant a context defines, named as the autoloader names it.
  def definitions
    @definitions ||= @root.glob("app/contexts/*/**/*.rb").to_h do |file|
      context, path = file.relative_path_from(@root.join("app/contexts")).to_s.split("/", 2)
      layer_root = ContextLayout::LAYER_ROOTS.select { |dir| path.start_with?("#{dir}/") }.max_by(&:length)
      layer_root ||= path.split("/").first
      name = "#{context.camelize}::#{path.delete_prefix("#{layer_root}/").delete_suffix(".rb").camelize}"

      [ name, Definition.new(name: name, context: context.camelize, layer: path.split("/").first.delete_suffix(".rb")) ]
    end
  end

  def references(file, path)
    source = file.read
    # Templates compile to a method body, where `yield` is valid.
    source = "def __template; #{ActionView::Template::Handlers::ERB::Erubi.new(source).src}\nend" if file.extname == ".erb"

    result = Prism.parse(source)
    raise "cannot parse #{path}: #{result.errors.first.message}" unless result.success?

    Collector.new.tap { |collector| result.value.accept(collector) }.references
  end

  # Collects constant references together with the scopes they are looked up in.
  class Collector < Prism::Visitor
    attr_reader :references

    def initialize
      super
      @references = []
      @scopes = []
    end

    def visit_constant_read_node(node)
      record(node.name.to_s, node)
    end

    def visit_constant_path_node(node)
      record(node.full_name, node)
    rescue Prism::ConstantPathNode::DynamicPartsInConstantPathError
      visit_child_nodes(node)
    end

    def visit_module_node(node)
      visit(node.constant_path)
      within(node.constant_path) { visit(node.body) }
    end

    def visit_class_node(node)
      visit(node.constant_path)
      visit(node.superclass)
      within(node.constant_path) { visit(node.body) }
    end

    private

    def within(constant_path)
      name = constant_path.slice
      @scopes.push(name.start_with?("::") || @scopes.empty? ? name.delete_prefix("::") : "#{@scopes.last}::#{name}")
      yield
    ensure
      @scopes.pop
    end

    def record(name, node)
      # "" is the top level; a leading :: skips the enclosing scopes.
      scopes = name.start_with?("::") ? [ "" ] : [ *@scopes.reverse, "" ]

      @references << Reference.new(name: name.delete_prefix("::"), scopes: scopes, line: node.location.start_line)
    end
  end
end
