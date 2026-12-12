class PurgeUnattachedBlobsJob < ApplicationJob
  RETENTION = 1.day

  def perform
    ActiveStorage::Blob.unattached.where(created_at: ...RETENTION.ago).find_each(&:purge)
  end
end
