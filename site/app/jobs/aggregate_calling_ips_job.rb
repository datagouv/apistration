class AggregateCallingIpsJob < ApplicationJob
  queue_as :default

  def perform
    CallingIpsAggregation.new.call
  end
end
