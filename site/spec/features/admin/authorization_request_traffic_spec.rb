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

  describe 'origin of the IPs' do
    let(:storage) { ActiveStorage::Blob.service }

    before do
      [GeoipCountries, GeoipOperators].each(&:forget)
      store('geoip/GeoLite2-Country.mmdb', 'geolite2_country_test.mmdb')
      store('geoip/GeoLite2-ASN.mmdb', 'geolite2_asn_test.mmdb')
    end

    after do
      %w[geoip/GeoLite2-Country.mmdb geoip/GeoLite2-ASN.mmdb].each { |key| storage.delete(key) }
      [GeoipCountries, GeoipOperators].each(&:forget)
    end

    def store(key, fixture)
      storage.upload(key, StringIO.new(file_fixture("geoip/#{fixture}").binread))
    end

    def row_of(address)
      find('tr', text: address)
    end

    it 'flags an IP of another country of the European Union as outside France, with its country' do
      log_call(address: '203.0.113.129')

      traffic('ips')

      expect(row_of('203.0.113.129')).to have_css('.fr-badge', exact_text: 'hors France : Allemagne')
      expect(page).to have_no_text('hors UE')
    end

    it 'flags an IP of a country outside the European Union as such, with its country' do
      log_call(address: '198.51.100.7')

      traffic('ips')

      expect(row_of('198.51.100.7')).to have_css('.fr-badge', exact_text: 'hors UE : États-Unis')
      expect(page).to have_no_text('hors France')
    end

    it 'flags neither France, nor its overseas territories, nor an IP whose country is unknown' do
      ['203.0.113.1', '203.0.113.65', '192.0.2.1', nil].each { |address| log_call(address:) }

      traffic('ips')

      expect(page).to have_css('tbody tr', count: 4)
      expect(page).to have_no_text(/hors France|hors UE|indisponibles/)
    end

    it 'names the network operator of each IP, for information, and says when it is unknown' do
      ['203.0.113.1', '198.51.100.7', '192.0.2.1'].each { |address| log_call(address:) }

      traffic('ips')

      expect(row_of('203.0.113.1')).to have_css('td', exact_text: 'Exemple Télécom SA')
      expect(row_of('198.51.100.7')).to have_css('td', exact_text: 'EXAMPLE-CLOUD-02')
      expect(row_of('192.0.2.1')).to have_css('td', exact_text: 'inconnu')
      expect(page).to have_no_css('.fr-badge', text: /EXAMPLE|Exemple/i)
    end

    it 'still lists the IPs, saying their origin is not known, while no database was stored' do
      %w[geoip/GeoLite2-Country.mmdb geoip/GeoLite2-ASN.mmdb].each { |key| storage.delete(key) }
      log_call(address: '198.51.100.7')

      traffic('ips')

      expect(row_of('198.51.100.7')).to have_text('hors liste autorisée')
      expect(page).to have_text('Pays des adresses IP indisponibles')
      expect(page).to have_text('Opérateurs des adresses IP indisponibles')
    end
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
    let(:editor_token) { create(:editor_token) }

    def editor_call(address, attributed_to:)
      create(:access_log, token: nil, token_id: editor_token.id, authorization_request_id: attributed_to&.id, ip: address, status: '200', timestamp: 1.hour.ago)
    end

    it 'counts the calls the API attributed to the habilitation, apart from those of the habilitation tokens' do
      log_call(address: '203.0.113.10')
      2.times { editor_call('198.51.100.1', attributed_to: authorization_request) }
      editor_call('198.51.100.2', attributed_to: nil)
      editor_call('198.51.100.3', attributed_to: create(:authorization_request))

      traffic('volumes')
      expect(busy_volume_rows.map { |cells| cells.first(2) }).to eq([%w[3 2]])

      traffic('ips')
      expect(page).to have_text('198.51.100.1')
      expect(page).to have_no_text(/198\.51\.100\.[23]/)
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
