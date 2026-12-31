class Admin::VersionMigrationCampaigns::CheckRecipients < ApplicationInteractor
  def call
    context.selection = context.selection.reread

    context.fail! unless context.selection.recipients.any? && context.selection.digest == context.reviewed_digest
  end
end
