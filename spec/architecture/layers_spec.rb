require "rails_helper"
require "tmpdir"
require "support/layer_rules"

# Layer and public/ rules that Packwerk cannot see (docs/adr/0004).
RSpec.describe LayerRules do
  it "are followed by the application" do
    expect(described_class.new(Rails.root).violations).to eq([])
  end

  describe "detection" do
    let(:root) { Pathname(Dir.mktmpdir) }
    let(:violations) { described_class.new(root).violations }

    before do
      write "app/contexts/orders/public/orders_api.rb", "module Orders\n  class OrdersApi; end\nend\n"
      write "app/contexts/orders/domain/order.rb", "module Orders\n  class Order; end\nend\n"
      write "app/contexts/orders/domain/events/order_placed.rb", "module Orders\n  OrderPlaced = Data.define(:id)\nend\n"
      write "app/contexts/orders/infrastructure/order_record.rb",
        "module Orders\n  class OrderRecord < ApplicationRecord; end\nend\n"
    end

    after { FileUtils.remove_entry(root) }

    def write(path, source)
      file = root.join(path)
      file.dirname.mkpath
      file.write(source)
    end

    def in_orders(expression)
      "module Orders\n  class Thing\n    def call = #{expression}\n  end\nend\n"
    end

    %w[Rails ActiveRecord ActiveStorage Turbo ActionController ApplicationRecord].each do |constant|
      it "rejects #{constant} in domain/" do
        write "app/contexts/orders/domain/thing.rb", in_orders("#{constant}::Anything")

        expect(violations).to eq([ "app/contexts/orders/domain/thing.rb:3: domain/ must not use #{constant}::Anything" ])
      end
    end

    %w[application/commands ui/controllers].each do |directory|
      %w[ActiveRecord::Base ::ApplicationRecord].each do |constant|
        it "rejects #{constant} in #{directory}/" do
          write "app/contexts/orders/#{directory}/thing.rb", in_orders(constant)

          expect(violations.size).to eq(1)
        end
      end
    end

    %w[ActiveStorage::Blob].each do |constant|
      %w[application/commands ui/controllers public].each do |directory|
        it "rejects #{constant} in #{directory}/" do
          write "app/contexts/orders/#{directory}/thing.rb", in_orders(constant)

          expect(violations)
            .to eq([ "app/contexts/orders/#{directory}/thing.rb:3: #{directory.split("/").first}/ must not use #{constant}" ])
        end
      end
    end

    %w[
      Turbo::StreamsChannel ActionView::Base ActionController::Base ::ApplicationController
      ActionCable::Server::Base ActionDispatch::Http::UploadedFile
    ].each do |constant|
      it "rejects #{constant} in application/ and allows it in ui/" do
        write "app/contexts/orders/application/thing.rb", in_orders(constant)
        write "app/contexts/orders/ui/thing_page.rb", in_orders(constant)

        expect(violations)
          .to eq([ "app/contexts/orders/application/thing.rb:3: application/ must not use #{constant.delete_prefix("::")}" ])
      end
    end

    # One constant per layer, and which layers may refer to it.
    {
      "Order" => [ "domain/order", %w[domain application infrastructure ui public registration] ],
      "PlaceOrder" => [ "application/place_order", %w[application infrastructure ui public registration] ],
      "OrderRecord" => [ "infrastructure/order_record", %w[infrastructure registration] ],
      "OrderPage" => [ "ui/order_page", %w[ui registration] ],
      "OrdersApi" => [ "public/orders_api", %w[public registration] ]
    }.each do |constant, (definition, allowed)|
      %w[domain application infrastructure ui public registration].each do |source|
        verdict = allowed.include?(source) ? "allows" : "rejects"

        it "#{verdict} a use of #{definition} from #{source}" do
          write "app/contexts/orders/#{definition}.rb", "module Orders\n  class #{constant}; end\nend\n"
          path = "app/contexts/orders/#{source == "registration" ? "registration" : "#{source}/thing"}.rb"
          write path, in_orders("#{constant}.new")

          label = source == "registration" ? path : "#{source}/"
          expected = allowed.include?(source) ? [] : [ "#{path}:3: #{label} must not use Orders::#{constant}" ]
          expect(violations).to eq(expected)
        end
      end
    end

    it "rejects another context's internals in a registration unit" do
      write "app/contexts/billing/registration.rb", "module Billing\n  Orders::OrderPlaced\nend\n"

      expect(violations).to eq([
        "app/contexts/billing/registration.rb:2: only Orders's public/ may be used from outside, not Orders::OrderPlaced"
      ])
    end

    it "lets only the composition root use a registration unit" do
      write "app/contexts/orders/registration.rb", "module Orders\n  module Registration; end\nend\n"
      write "config/initializers/contexts.rb", "Orders::Registration\n"
      write "app/contexts/orders/ui/thing.rb", in_orders("Registration")
      write "app/controllers/thing.rb", "Orders::Registration\n"

      expect(violations.map { |violation| violation[/\A[^:]+/] })
        .to eq(%w[app/contexts/orders/ui/thing.rb app/controllers/thing.rb])
    end

    %w[domain application ui/components].each do |directory|
      it "rejects infrastructure classes in #{directory}/" do
        write "app/contexts/orders/#{directory}/thing.rb", in_orders("OrderRecord.all")

        expect(violations)
          .to eq([ "app/contexts/orders/#{directory}/thing.rb:3: #{directory.split("/").first}/ must not use Orders::OrderRecord" ])
      end
    end

    it "rejects ActiveRecord and infrastructure classes in templates" do
      write "app/contexts/orders/ui/views/orders/index.html.erb", <<~ERB
        <%= form_with url: "/" do |form| %>
          <%= Orders::OrderRecord.count %>
          <% ActiveRecord::Base.connection %>
        <% end %>
      ERB

      expect(violations.map { |violation| violation[/:\d+: .*/] }).to eq([
        ":2: ui/ must not use Orders::OrderRecord",
        ":3: ui/ must not use ActiveRecord::Base"
      ])
    end

    [
      "app/shared/thing.rb",
      "app/contexts/billing/application/thing.rb",
      "app/controllers/thing.rb",
      "lib/tasks/thing.rake",
      "config/initializers/thing.rb"
    ].each do |path|
      it "rejects a non-public constant of a context used in #{path}" do
        write path, "Orders::OrderPlaced\n"

        expect(violations).to eq([ "#{path}:1: only Orders's public/ may be used from outside, not Orders::OrderPlaced" ])
      end
    end

    it "rejects a non-public constant reached by reopening the context namespace" do
      write "app/models/thing.rb", "module Orders\n  Order::LIMIT\nend\n"

      expect(violations.size).to eq(1)
    end

    it "rejects a non-public constant in a layout" do
      write "app/views/layouts/application.html.erb", "<%= yield %>\n<%= Orders::Order %>\n"

      expect(violations.size).to eq(1)
    end

    it "allows public constants from outside" do
      write "app/contexts/billing/application/thing.rb", "Orders::OrdersApi::Anything\nOrders::OrdersApi.new\n"

      expect(violations).to eq([])
    end

    it "allows the composition root and the routes to use any constant" do
      write "config/initializers/contexts.rb", "Orders::OrderRecord\n"
      write "config/routes.rb", "Orders::Order\n"

      expect(violations).to eq([])
    end

    it "allows infrastructure to use ActiveRecord and the domain" do
      write "app/contexts/orders/infrastructure/thing.rb", in_orders("[ ActiveRecord::Base, Order, OrderRecord ]")

      expect(violations).to eq([])
    end

    it "ignores comments, strings and a context's own namesake of a framework constant" do
      write "app/contexts/orders/domain/rails.rb", "module Orders\n  class Rails; end\nend\n"
      write "app/contexts/orders/domain/thing.rb", "# No ActiveRecord here.\n#{in_orders('[ Rails, "Turbo" ]')}"

      expect(violations).to eq([])
    end

    it "fails on a file it cannot parse instead of passing it" do
      write "app/contexts/orders/domain/thing.rb", "module Orders\n"

      expect { violations }.to raise_error(/cannot parse app.contexts.orders.domain.thing.rb/)
    end
  end
end
