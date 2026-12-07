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
