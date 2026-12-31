RSpec.shared_examples 'a version migration mailer' do |api:, api_name:|
  subject(:mail) { described_class.with(notification: campaign.notifications.find_by!(email: 'dsi@ville.fr')).notify }

  let(:campaign) { create(:version_migration_campaign, api:, body:) }
  let(:body) { "Bonjour,\n\nPassez à la v4 : https://#{api}.api.gouv.fr/catalogue?a=1&b=2." }
  let(:html) { mail.html_part.decoded.force_encoding('UTF-8') }
  let(:text) { mail.text_part.decoded.force_encoding('UTF-8') }

  before do
    create(:version_migration_notification, campaign:, authorization_request: create(:authorization_request, external_id: '101', api:), calls: { 'v3' => 1200, 'v2' => 3 })
    create(:version_migration_notification, campaign:, authorization_request: create(:authorization_request, external_id: '102', api:), email: 'autre@ville.fr')
  end

  it 'lists the habilitations of its only recipient, and is signed by the team' do
    expect(mail.to).to eq(['dsi@ville.fr'])
    expect(mail.from).to eq(["support@#{api}.api.gouv.fr"])
    [html, text].each do |part|
      expect(part).to include('n° 101', "L'équipe #{api_name}").or include('n° 101', "L&#39;équipe #{api_name}")
      expect(part).to match(/v3\p{Space}:\p{Space}1\p{Space}200, v2\p{Space}:\p{Space}3/)
      expect(part).not_to include('n° 102')
    end
  end

  it 'makes the addresses clickable, leaving out the punctuation after them' do
    expect(html).to include(%(href="https://#{api}.api.gouv.fr/catalogue?a=1&amp;b=2")).and include('b=2</a>.')
    expect(text).to include("https://#{api}.api.gouv.fr/catalogue?a=1&b=2.")
  end

  context 'with French punctuation and brackets' do
    let(:body) { "Voir https://exemple.fr/v4\u00A0: puis https://exemple.fr/a_(b)." }

    it 'keeps the exact addresses' do
      expect(html).to include('href="https://exemple.fr/v4"', 'href="https://exemple.fr/a_(b)"')
    end
  end

  context 'when the message holds code' do
    let(:body) { '<%= 6 * 7 %> <script>alert(1)</script> **gras** https://x.fr/"onclick="alert(1)' }

    it 'shows it as typed, without running it' do
      expect(text).to include(body)
      expect(html).to include('&lt;%= 6 * 7 %&gt;', '&lt;script&gt;', '**gras**')
      expect(html).not_to match(/<script|<a[^>]*onclick/)
    end
  end
end
