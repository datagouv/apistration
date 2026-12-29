FactoryBot.define do
  factory :provider_incident_notification do
    admin factory: %i[user admin]
    namespace { 'entreprise' }
    provider_uid { 'insee' }
    subject { "Incident sur l'API" }
    body { 'Vos API ne répondent plus depuis 10h.' }

    before(:create) { |notification| create(:provider_member, provider_uid: notification.provider_uid) }
  end
end
