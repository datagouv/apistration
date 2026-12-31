class Admin::VersionMigrationCampaigns::CaptureAttributes < ApplicationInteractor
  def call
    context.admin_after_attributes = context.campaign.slice('endpoint_uid', 'subject').merge(
      'people_count' => context.selection.recipients.size,
      'authorization_requests_count' => context.selection.callers_to_warn.size
    )
  end
end
