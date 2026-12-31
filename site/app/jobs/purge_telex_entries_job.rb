class PurgeTelexEntriesJob < ApplicationJob
  def perform
    TelexEntry.expired.in_batches.delete_all
  end
end
