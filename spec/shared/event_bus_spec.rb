require "rails_helper"

RSpec.describe Shared::EventBus do
  subject(:bus) { described_class.new }

  let(:received) { [] }

  before do
    stub_const("ThingHappened", Data.define(:id))
    stub_const("OtherThingHappened", Data.define(:id))
  end

  # Subscriptions live in ActiveSupport::Notifications, which is process-global.
  after { bus.clear }

  it "delivers a published event to its subscriber before publish returns" do
    bus.subscribe(ThingHappened) { |event| received << event }

    bus.publish(ThingHappened.new(id: 1))

    expect(received).to eq([ ThingHappened.new(id: 1) ])
  end

  it "delivers to every subscriber of the event class" do
    bus.subscribe(ThingHappened) { |event| received << [ :first, event.id ] }
    bus.subscribe(ThingHappened) { |event| received << [ :second, event.id ] }

    bus.publish(ThingHappened.new(id: 1))

    expect(received).to contain_exactly([ :first, 1 ], [ :second, 1 ])
  end

  it "does not deliver events of another class" do
    bus.subscribe(ThingHappened) { |event| received << event }

    bus.publish(OtherThingHappened.new(id: 1))

    expect(received).to be_empty
  end

  it "stops delivering to a subscription that was removed" do
    subscription = bus.subscribe(ThingHappened) { received << :removed }
    bus.subscribe(ThingHappened) { received << :kept }

    bus.unsubscribe(subscription)
    bus.publish(ThingHappened.new(id: 1))

    expect(received).to eq([ :kept ])
  end

  it "removes all of its subscriptions on clear" do
    bus.subscribe(ThingHappened) { |event| received << event }
    bus.subscribe(OtherThingHappened) { |event| received << event }

    bus.clear
    bus.publish(ThingHappened.new(id: 1))
    bus.publish(OtherThingHappened.new(id: 2))

    expect(received).to be_empty
  end
end
