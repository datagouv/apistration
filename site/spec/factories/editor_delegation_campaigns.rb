FactoryBot.define do
  factory :editor_delegation_campaign do
    editor
    sequence(:name) { |n| "Campagne #{n}" }
    api { 'particulier' }
    datapass_form_uid { 'api-particulier-tarification-eaje' }
    cadre_juridique_url { 'https://www.legifrance.gouv.fr/loi/1' }

    trait :imported do
      last_imported_at { Time.zone.now }
    end
  end
end
