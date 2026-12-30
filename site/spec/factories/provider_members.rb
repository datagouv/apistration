FactoryBot.define do
  factory :provider_member do
    user
    provider_uid { 'insee' }
    kind { 'technical' }

    trait :with_dashboard_access do
      user { association(:user, provider_uids: [provider_uid]) }
    end
  end
end
