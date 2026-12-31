class VersionUsageJob < ApplicationJob
  include GoodJob::ActiveJobExtensions::Concurrency

  without_retry

  queue_as :default

  good_job_control_concurrency_with(total_limit: 1, key: -> { "version_usage_#{arguments.join('_')}" })

  def perform(api, endpoint_uid)
    usage = VersionMigration::Usage.new(api, EndpointVersions.find(api, endpoint_uid))
    return if usage.result

    usage.compute
  rescue StandardError
    usage&.fail!
    raise
  end
end
