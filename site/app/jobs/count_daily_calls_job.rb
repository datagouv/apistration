class CountDailyCallsJob < ApplicationJob
  queue_as :default

  def perform
    DailyCallsCounter.new.call
  end
end
