require "rails_helper"
require "support/message_bus_examples"

RSpec.describe Shared::QueryBus do
  it_behaves_like "a message bus"
end
