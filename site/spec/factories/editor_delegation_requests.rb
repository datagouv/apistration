FactoryBot.define do
  factory :editor_delegation_request do
    editor_delegation_campaign
    siret { generate(:siret) }
    contact_email { generate(:email) }
    imported_at { editor_delegation_campaign.last_imported_at || Time.zone.now }
    authorization_request do
      association :authorization_request, :without_external_id,
        status: 'draft',
        api: editor_delegation_campaign.api,
        siret:,
        demarche: editor_delegation_campaign.datapass_form_uid
    end
  end
end
