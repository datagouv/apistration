RSpec.shared_examples 'a provider incident mailer' do |namespace:, provider_uid:|
  subject(:mail) { described_class.with(notification:).notify }

  let(:notification) { create(:provider_incident_notification, namespace:, provider_uid:, body: "Bonjour,\n\nPanne de l'API <test> & co") }

  before { create(:provider_member, provider_uid:) }

  it 'leaves from the team address, with every member of the provider in copy' do
    expect(mail.from).to eq(["equipe@#{namespace}.api.gouv.fr"])
    expect(mail.to).to eq(["equipe@#{namespace}.api.gouv.fr"])
    expect(mail.cc).to match_array(ProviderMember.where(provider_uid:).map(&:email))
    expect(mail.cc.size).to eq(2)
  end

  it 'is a plain text email holding the message as typed, without layout nor attachment' do
    expect(mail.mime_type).to eq('text/plain')
    expect(mail).not_to be_multipart
    expect(mail.body.decoded.force_encoding('UTF-8')).to eq("Bonjour,\n\nPanne de l'API <test> & co")
  end
end
