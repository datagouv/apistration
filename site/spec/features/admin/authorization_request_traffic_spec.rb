RSpec.describe 'Admin: habilitation traffic', app: :api_entreprise do
  include ActiveSupport::Testing::TimeHelpers

  let(:admin) { create(:user, :admin) }
  let(:authorization_request) { create(:authorization_request, :with_demandeur, external_id: '46238') }
  let(:token) { create(:token, authorization_request:, intitule: authorization_request.intitule) }
  let(:other_token) { create(:token) }

  let(:moment) { 1.hour.ago.beginning_of_minute + 10.seconds }

  def traffic(section, fenetre: '7j')
    visit admin_authorization_request_traffic_path(authorization_request, section:, fenetre:)
  end

  def busy_volume_rows
    page.all('tbody tr').map { |row| row.all('td').map(&:text).drop(1) }.reject { |cells| cells.first == '0' }
  end

  def log_call(address:, status: '200', logged_at: 1.hour.ago, logged_token: token, **attributes)
    create(:access_log, token: logged_token, ip: address, status:, timestamp: logged_at, controller: 'api_entreprise/v3/insee/unites_legales', **attributes)
  end

  before do
    login_as(admin)
    create(:authorization_request_security_settings, authorization_request:, allowed_ips: ['203.0.113.0/24'], rate_limit_per_minute: 1)
  end

  it 'opens the traffic tab on the chosen window, warning that requests blocked before the API are absent' do
    token

    visit admin_authorization_request_path(authorization_request, onglet: 'trafic', fenetre: '30j')

    expect(page).to have_css('#authorization-request-trafic[aria-selected="true"]')
    within('#authorization-request-trafic-panel') do
      expect(page).to have_text('ne figurent pas ici')
      expect(page).to have_css('a[aria-current="true"]', text: '30 jours')
      expect(page).to have_no_css('a[aria-current="true"]', text: '7 jours')
      expect(page).to have_css("turbo-frame#traffic_ips[src*='fenetre=30j'][loading='lazy']")
    end
  end

  it 'lists the IPs calling with the tokens of the habilitation, flagging those outside its allowlist' do
    log_call(address: '203.0.113.10', logged_at: 3.days.ago)
    2.times { log_call(address: '198.51.100.7', status: '403') }
    log_call(address: '192.0.2.99', logged_token: other_token)

    traffic('ips')

    expect(page).to have_css('tr', text: /198\.51\.100\.7\s+2\s+2.*hors liste autorisée.*apparue dans les dernières 48 h/m)
    expect(find('tr', text: '203.0.113.10')).to have_no_text(/hors liste autorisée|apparue/)
    expect(page).to have_no_text('192.0.2.99')
  end

  it 'leaves out calls older than the chosen window' do
    log_call(address: '198.51.100.7', logged_at: 10.days.ago)

    traffic('ips', fenetre: '7j')
    expect(page).to have_text('Aucune requête sur cette période.')

    traffic('ips', fenetre: '30j')
    expect(page).to have_text('198.51.100.7')
  end

  it 'counts calls per day by kind of status, throttled ones with other client errors and unclassified ones apart' do
    log_call(address: '203.0.113.10', logged_at: moment)
    %w[401 403].each { |status| log_call(address: '203.0.113.10', status:, logged_at: moment) }
    3.times { log_call(address: '203.0.113.10', status: '429', logged_at: moment) }
    log_call(address: '203.0.113.10', status: '404', logged_at: moment)
    log_call(address: '203.0.113.10', status: nil, logged_at: moment)

    traffic('volumes')

    expect(busy_volume_rows).to eq([%w[8 0 1 2 4 0 1]])
  end

  describe 'calls of an editor through a delegation' do
    let(:editor) { create(:editor) }
    let(:editor_token) { create(:editor_token, editor:) }
    let!(:delegation) { create(:editor_delegation, editor:, authorization_request:, created_at: 2.days.ago) }
    let(:other_delegation) { create(:editor_delegation, editor:) }

    def editor_call(address, logged_at: 1.hour.ago, **params)
      create(:access_log, token: nil, token_id: editor_token.id, ip: address, status: '200', timestamp: logged_at, params:)
    end

    it 'counts the calls for the SIRET of the habilitation naming its delegation or none, apart from those of the habilitation tokens' do
      log_call(address: '203.0.113.10')
      editor_call('198.51.100.1', delegation_id: delegation.id, recipient: authorization_request.siret)
      editor_call('198.51.100.2', delegation_id: ' ', recipient: authorization_request.siret)
      editor_call('198.51.100.3', recipient: '13002526500021')
      editor_call('198.51.100.4', delegation_id: other_delegation.id, recipient: authorization_request.siret)
      editor_call('198.51.100.5', logged_at: 3.days.ago, recipient: authorization_request.siret)
      editor_call('198.51.100.6', delegation_id: delegation.id, recipient: '13002526500021')

      traffic('volumes')
      expect(busy_volume_rows.map { |cells| cells.first(2) }).to eq([%w[3 2]])

      traffic('ips')
      expect(page).to have_text('198.51.100.1')
      expect(page).to have_text('198.51.100.2')
      expect(page).to have_no_text(/198\.51\.100\.[3-6]/)
    end

    it 'counts a recipient of the same SIREN only when the habilitation accepts them' do
      editor_call('198.51.100.3', recipient: '13002526500021')
      authorization_request.security_settings.update!(accept_same_siren_recipients: true)

      traffic('ips')
      expect(page).to have_text('198.51.100.3')
    end

    it 'stops counting the calls made after the delegation was revoked' do
      editor_call('198.51.100.1', logged_at: 3.hours.ago, recipient: authorization_request.siret)
      delegation.update!(revoked_at: 2.hours.ago)
      editor_call('198.51.100.2', recipient: authorization_request.siret)

      traffic('ips')
      expect(page).to have_text('198.51.100.1')
      expect(page).to have_no_text('198.51.100.2')
    end
  end

  it 'charts every hour of the last 24 hours, quiet ones at zero' do
    travel_to(Time.zone.local(2026, 6, 15, 12, 30)) do
      log_call(address: '203.0.113.10', logged_at: moment)
      log_call(address: '203.0.113.10', status: '500', logged_at: moment)

      traffic('volumes', fenetre: '24h')

      expect(JSON.parse(find('bar-chart')['y']).map(&:sum)).to eq([1, 0, 0, 1, 0])
      expect(page.all('tbody tr').size).to eq(25)
      expect(busy_volume_rows.size).to eq(1)
    end
  end

  it 'counts calls per endpoint, version and status' do
    log_call(address: '203.0.113.10', api_version: '3')
    2.times { log_call(address: '203.0.113.10', api_version: '4') }

    traffic('endpoints')

    expect(page.all('tbody tr').map { |row| row.all('td').map(&:text) }).to eq([
      ['api_entreprise/v3/insee/unites_legales', '4', '200', '2'],
      ['api_entreprise/v3/insee/unites_legales', '3', '200', '1']
    ])
  end

  it 'flags a minute reaching the rate limit of the habilitation' do
    log_call(address: '203.0.113.10', logged_at: moment)

    traffic('temporality')

    expect(page).to have_text('limite actuelle de 1 / min atteinte')
  end

  it 'says there is no traffic to show for a habilitation without token nor delegation' do
    visit admin_authorization_request_path(authorization_request, onglet: 'trafic')

    within('#authorization-request-trafic-panel') do
      expect(page).to have_text('Aucun jeton ni délégation éditeur pour cette habilitation')
      expect(page).to have_no_css('turbo-frame')
    end
  end

  it 'ranks the most frequent recipients first' do
    log_call(address: '203.0.113.10', params: { 'recipient' => '21750001600019' })
    2.times { log_call(address: '203.0.113.10', params: { 'recipient' => '13002526500013' }) }

    traffic('params')

    expect(page.all('ol li').map(&:text)).to eq(['13002526500013 : 2', '21750001600019 : 1'])
  end
end
