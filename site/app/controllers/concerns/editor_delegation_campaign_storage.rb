module EditorDelegationCampaignStorage
  extend ActiveSupport::Concern

  included do
    rescue_from StorageUnavailable do |error|
      Sentry.capture_exception(error)
      error_message(title: t('editor_delegation_campaigns.storage_unavailable.title'), description: t('editor_delegation_campaigns.storage_unavailable.description'))
      redirect_to admin_editor_delegation_campaign_path(@editor, @campaign)
    end
  end
end
