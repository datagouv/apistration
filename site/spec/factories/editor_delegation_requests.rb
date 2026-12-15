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

    trait :with_dpo do
      delegue_protection_donnees_given_name { 'Dominique' }
      delegue_protection_donnees_family_name { 'Leroy' }
      delegue_protection_donnees_email { 'dpo@saint-exemple.fr' }
      delegue_protection_donnees_phone_number { '0123456789' }
      delegue_protection_donnees_job_title { 'DPO' }
    end

    trait :with_contact_metier do
      contact_metier_given_name { 'Dominique' }
      contact_metier_family_name { 'Petit' }
      contact_metier_job_title { 'Responsable des achats' }
      contact_metier_email { 'achats-metier@saint-exemple.fr' }
      contact_metier_phone_number { '0123456780' }
    end

    trait :submitted do
      with_dpo

      submitted_at { Time.zone.now }
      submitted_by_user factory: :user
    end
  end
end
