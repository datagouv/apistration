class PrefillDataProtectionOfficersJob < ApplicationJob
  def perform(campaign)
    return if campaign.datapass_data['delegue_protection_donnees_email'].present?

    campaign.editor_delegation_requests.awaiting_data_protection_officer.group_by(&:siren).each do |siren, requests|
      contact = DataProtectionOfficerDirectory.find(siren)
      next unless URI::MailTo::EMAIL_REGEXP.match?(contact['delegue_protection_donnees_email'].to_s)

      requests.each { |request| request.prefill_data_protection_officer_from_cnil!(contact) }
    end
  end
end
