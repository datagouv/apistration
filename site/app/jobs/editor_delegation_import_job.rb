class EditorDelegationImportJob < ApplicationJob
  discard_on StandardError
  retry_on Faraday::ServerError,
    Faraday::ConnectionFailed,
    Faraday::TooManyRequestsError,
    INSEEAPIAuthentication::TemporaryError,
    INSEESireneAPIClient::InvalidPayloadError,
    wait: :polynomially_longer,
    attempts: 10

  after_discard do |job, error|
    Sentry.capture_exception(error)
    campaign_id, _blob_id, _admin_id, _namespace, import_token = job.arguments
    EditorDelegationCampaign.find_by(id: campaign_id)&.finish_import!({ 'error' => error_report(error) }, import_token:)
  end

  def perform(campaign_id, blob_id, admin_id, namespace, import_token)
    campaign = EditorDelegationCampaign.find(campaign_id)
    return unless campaign.import_token == import_token

    SecurityEvent.assign_namespace(namespace)

    blob = ActiveStorage::Blob.find(blob_id)
    result = Admin::EditorDelegationCampaigns::Import.call(editor_delegation_campaign: campaign, rows: EditorDelegationImport::CsvFile.parse(StorageUnavailable.guard { blob.download }), admin: User.find(admin_id), namespace:)

    campaign.finish_import!(result.success? ? result.report : { 'error' => result.message }, import_token:)
    blob.purge_later
  end

  private

  def error_report(error)
    case error
    when StorageUnavailable then I18n.t('editor_delegation_campaigns.storage_unavailable.import_report')
    else error.message.scrub
    end
  end
end
