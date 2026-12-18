RSpec.shared_examples "a message bus" do
  subject(:bus) { described_class.new }

  let(:message_class) { Data.define(:name) }
  let(:handler) { ->(message) { "handled #{message.name}" } }

  it "dispatches a message to the handler registered for its class" do
    bus.register(message_class, handler)
    bus.register(Data.define(:name), ->(_) { "wrong handler" })

    expect(bus.call(message_class.new(name: "this"))).to eq("handled this")
  end

  it "raises when no handler is registered" do
    expect { bus.call(message_class.new(name: "this")) }
      .to raise_error(Shared::MessageBus::MissingHandler)
  end

  it "raises when a second handler is registered for the same class" do
    bus.register(message_class, handler)

    expect { bus.register(message_class, ->(_) { "other" }) }
      .to raise_error(Shared::MessageBus::DuplicateHandler)
  end
end
