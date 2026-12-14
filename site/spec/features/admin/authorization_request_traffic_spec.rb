RSpec.describe 'Admin: habilitation traffic', app: :api_entreprise do
  let(:admin) { create(:user, :admin) }
  let(:authorization_request) { create(:authorization_request, :with_demandeur, external_id: '46238') }
  let(:token) { create(:token, authorization_request:, intitule: authorization_request.intitule) }
  let(:other_token) { create(:token) }

  let(:moment) { 1.hour.ago.beginning_of_minute + 10.seconds }

  def traffic(section, fenetre: '7j')
    visit admin_authorization_request_traffic_path(authorization_request, section:, fenetre:)
  end

  def log_call(address:, status: '200', logged_at: 1.hour.ago, logged_token: token, **attributes)
    create(:access_log, token: logged_token, ip: address, status:, timestamp: logged_at, controller: 'api_entreprise/v3/insee/unites_legales', **attributes)
  end

  before do
    login_as(admin)
    create(:authorization_request_security_settings, authorization_request:, allowed_ips: ['203.0.113.0/24'], rate_limit_per_minute: 1)
  end

  it 'opens the traffic tab on the chosen window, warning that requests blocked before the API are absent' do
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

  it 'counts calls per day by kind of status, unclassified ones apart' do
    log_call(address: '203.0.113.10', logged_at: moment)
    %w[401 403].each { |status| log_call(address: '203.0.113.10', status:, logged_at: moment) }
    3.times { log_call(address: '203.0.113.10', status: '429', logged_at: moment) }
    log_call(address: '203.0.113.10', status: '404', logged_at: moment)
    log_call(address: '203.0.113.10', status: nil, logged_at: moment)

    traffic('volumes')

    expect(page.all('tbody tr td').map(&:text).drop(1)).to eq(%w[8 1 2 3 1 0 1])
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

  it 'flags a minute busier than the rate limit of the habilitation' do
    2.times { log_call(address: '203.0.113.10', logged_at: moment) }

    traffic('temporality')

    expect(page).to have_text('au-dessus de la limite de 1 / min')
  end

  it 'ranks the most frequent recipients first' do
    log_call(address: '203.0.113.10', params: { 'recipient' => '21750001600019' })
    2.times { log_call(address: '203.0.113.10', params: { 'recipient' => '13002526500013' }) }

    traffic('params')

    expect(page.all('ol li').map(&:text)).to eq(['13002526500013 : 2', '21750001600019 : 1'])
  end
end
