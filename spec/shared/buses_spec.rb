require "rails_helper"

RSpec.describe Shared::Buses do
  # Rebuild whatever the application wires up at boot.
  after { Rails.application.reloader.prepare! }

  it "gives out one command bus and one query bus" do
    expect(described_class.command).to be_a(Shared::CommandBus).and equal(described_class.command)
    expect(described_class.query).to be_a(Shared::QueryBus).and equal(described_class.query)
  end

  it "forgets every registration on reset" do
    message_class = Data.define
    described_class.command.register(message_class, ->(_) { })

    described_class.reset!

    expect { described_class.command.call(message_class.new) }
      .to raise_error(Shared::MessageBus::MissingHandler)
  end

  it "drops event subscriptions on reset" do
    stub_const("ThingHappened", Data.define)
    received = []
    described_class.events.subscribe(ThingHappened) { |event| received << event }

    described_class.reset!
    described_class.events.publish(ThingHappened.new)

    expect(received).to be_empty
  end
end
