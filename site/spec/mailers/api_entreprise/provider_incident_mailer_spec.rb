RSpec.describe APIEntreprise::ProviderIncidentMailer do
  it_behaves_like 'a provider incident mailer', namespace: 'entreprise', provider_uid: 'insee'
end
