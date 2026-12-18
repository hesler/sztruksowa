require "rails_helper"
require "support/message_bus_examples"

RSpec.describe Shared::CommandBus do
  it_behaves_like "a message bus"
end
