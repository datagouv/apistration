RSpec.describe 'Admin: usage of old versions', app: :api_entreprise do
  include ActiveJob::TestHelper
  include ActiveSupport::Testing::TimeHelpers

  let(:endpoint_uid) { 'insee/etablissements' }
  let(:editor) { create(:editor, name: 'Éditeur Alpha') }

  before do
    Rails.cache.clear
    login_as(create(:user, :admin))
  end

  after { Rails.cache.clear }

  def habilitation(external_id, delegated_to: nil, technique: nil, demandeur: nil, **attributes)
    create(:authorization_request, :with_demandeur, external_id:, status: 'validated', demandeur: demandeur && create(:user, email: demandeur), **attributes).tap do |authorization_request|
      create(:user_authorization_request_role, :contact_technique, authorization_request:, user: User.find_by(email: technique) || create(:user, email: technique)) if technique
      create(:editor_delegation, editor: delegated_to, authorization_request:) if delegated_to
    end
  end

  def calls(authorization_request, count: 1, version: 'v3', called_at: 1.day.ago, **attributes)
    count.times do
      create(:access_log, token: nil, authorization_request_id: authorization_request.id, api_version: version, timestamp: called_at, status: '200', controller: 'api_entreprise/v3_and_more/insee/etablissements', **attributes)
    end
  end

  def show_usage
    visit admin_version_usage_path(endpoint_uid:)
    perform_enqueued_jobs(only: VersionUsageJob)
    visit admin_version_migrations_path(endpoint_uid:)
  end

  def group_row(name)
    find('#callers > tbody > tr:first-child', text: name)
  end

  def details_of(name)
    find('tr[id^="group-"]', text: "Habilitations : #{name}", visible: :all)
  end

  it 'lists the callers of old versions by editor, then those without editor', :js do
    create(:editor_contact, editor:, email: 'support@alpha.fr')
    calls(habilitation('101', delegated_to: editor, technique: 'dsi@ville.fr'), count: 3)
    calls(habilitation('102', technique: 'web@commune.fr'), count: 2)

    visit admin_users_path
    click_on 'Migrations de version'
    find_by_id('endpoint_uid-value').click
    find('[role="option"]', text: 'Données établissement (v4)', exact_text: true).click
    click_on 'Afficher les usagers'
    expect(page).to have_css('turbo-frame#version-usage[complete] #usage-running', text: 'Calcul en cours')
    perform_enqueued_jobs(only: VersionUsageJob)

    expect(page).to have_css('#callers-summary', text: /2 habilitations .* 3 personnes/, wait: 10)
    expect(page).to have_css('#usage-status', text: 'Calcul terminé')
    expect(all('#callers > tbody > tr:first-child').map { |row| row.all('td').map(&:text) }).to match([
      [/Éditeur Alpha/, '1', '3', '1 personne', '1 personne'],
      [/Sans éditeur/, '1', '2', 'Sans objet', '1 personne']
    ])
    expect(page).to have_no_text('dsi@ville.fr')

    click_on 'Voir le détail : Éditeur Alpha'

    expect(page).to have_text('support@alpha.fr')
    expect(page).to have_text('dsi@ville.fr')
    expect(page).to have_link('n° 101')
    expect(page).to have_no_text('web@commune.fr')
  end

  it 'adds up 3 months of calls, counting once those on the edge of two periods' do
    authorization_request = habilitation('101')

    freeze_time do
      [1.day.ago, 30.days.ago, 60.days.ago, 89.days.ago].each { |called_at| calls(authorization_request, called_at:) }
      calls(authorization_request, called_at: 91.days.ago, count: 5)

      show_usage
    end

    expect(group_row('Sans éditeur').all('td')[2]).to have_text('4', exact: true)
  end

  it 'leaves out refused calls and callers of the current version only' do
    calls(habilitation('101'), status: '403')
    calls(habilitation('103'), status: '401')
    calls(habilitation('102'), version: 'v4')

    show_usage

    expect(page).to have_text("Aucune habilitation active n'a appelé une ancienne version")
    expect(page).to have_no_text('1 habilitation')
  end

  it 'shows how far a habilitation is in its migration' do
    authorization_request = habilitation('101')
    calls(authorization_request, count: 2)
    calls(authorization_request, count: 5, version: 'v4')

    show_usage

    expect(details_of('Sans éditeur').find('tr', text: %r{n° 101.*\d{2}/\d{2}/\d{4}}m, visible: :all).all('td', visible: :all).map { |cell| cell.text(:all).strip }[1..2]).to eq(%w[2 5])
  end

  context 'with a sheet that has several old versions', app: :api_particulier do
    let(:endpoint_uid) { 'cnav/quotient_familial' }

    def quotient_familial_cells(external_id)
      details_of('Sans éditeur').find('tr', text: %r{n° #{external_id}.*\d{2}/\d{2}/\d{4}}m, visible: :all).all('td', visible: :all).drop(1).map { |cell| cell.text(:all).strip }
    end

    it 'counts each version apart and dates the last call' do
      on_both = habilitation('201', api: 'particulier')
      still_on_v3 = habilitation('202', api: 'particulier')
      calls(on_both, version: 'v2', controller: 'api_particulier/v2/cnav/quotient_familial_v2', called_at: 10.days.ago)
      calls(on_both, controller: 'api_particulier/v3_and_more/cnav/quotient_familial_with_civility', called_at: 40.days.ago)
      calls(habilitation('203', api: 'particulier'), version: 'v2', controller: 'api_particulier/v2/cnav/quotient_familial_v2')
      calls(still_on_v3, count: 2, controller: 'api_particulier/v3_and_more/cnav/quotient_familial_with_civility', called_at: 50.days.ago)
      calls(still_on_v3, count: 3, controller: 'api_particulier/v3_and_more/cnav/quotient_familial_with_civility', called_at: 5.days.ago)

      show_usage

      expect(page).to have_css('#callers-summary', text: '3 habilitations ont encore appelé v3 et v2')
      expect(group_row('Sans éditeur').all('td')[2]).to have_text('8', exact: true)
      expect(quotient_familial_cells('201')).to eq(['1', '1', '0', I18n.l(10.days.ago.to_date)])
      expect(quotient_familial_cells('202')).to eq(['5', '0', '0', I18n.l(5.days.ago.to_date)])
    end

    def france_connect_calls(client_id, version:, count: 1, called_at: 1.day.ago)
      count.times do
        create(:access_log, token: nil, api_version: version, timestamp: called_at, status: '200', controller: 'api_particulier/v3_and_more/cnav/quotient_familial_with_france_connect', params: { france_connect_client: { id: client_id, name: 'no_data_from_fc_v2' } })
      end
    end

    it 'tells apart the services calling an old version through FranceConnect, which no habilitation stands for' do
      france_connect_calls('portail-famille', version: 'v3', count: 2, called_at: 40.days.ago)
      france_connect_calls('portail-famille', version: 'v3', count: 1)
      france_connect_calls('cantine', version: 'v3')
      france_connect_calls('deja-migre', version: 'v4')

      show_usage

      expect(find_by_id('france-connect-services')).to have_text('2 services appellent une ancienne version par FranceConnect').and have_text('Client portail-famille : 3 appels').and have_text('Client cantine : 1 appel')
      expect(page).to have_no_text('deja-migre')
    end
  end

  it 'says how many closed habilitations are set aside, and that the suspended ones will be back' do
    calls(habilitation('101'))
    calls(habilitation('102', suspended_at: 1.day.ago))
    calls(create(:authorization_request, external_id: '103', status: 'archived'))
    calls(create(:authorization_request, external_id: '105', status: 'revoked'))
    calls(habilitation('104', api: 'particulier'))

    show_usage

    expect(page).to have_css('#callers-summary', text: '1 habilitation a encore appelé v3')
    expect(page).to have_css('#callers-closed', text: '2 habilitations archivées ou révoquées')
    expect(page).to have_css('#callers-suspended', text: "1 habilitation suspendue a aussi appelé une ancienne version : elle n'est pas listée, elle reviendra ici une fois réactivée.")
  end

  it 'puts back under its own contacts a habilitation whose delegation was revoked' do
    authorization_request = habilitation('101', technique: 'dsi@ville.fr')
    create(:editor_delegation, editor:, authorization_request:, revoked_at: 1.day.ago)
    calls(authorization_request)

    show_usage

    expect(details_of('Sans éditeur').text(:all)).to include('dsi@ville.fr')
    expect(page).to have_no_text('Éditeur Alpha')
  end

  it 'writes to the technical contact of a habilitation without editor, else to its requester' do
    calls(habilitation('101', technique: 'dsi@ville.fr', demandeur: 'maire@ville.fr'))
    calls(habilitation('102', demandeur: 'maire@commune.fr'))

    show_usage

    expect(details_of('Sans éditeur').text(:all)).to include('dsi@ville.fr', 'maire@commune.fr')
    expect(details_of('Sans éditeur').text(:all)).not_to include('maire@ville.fr')
  end

  it 'falls back to the other contacts of an editor, then to its members' do
    create(:editor_contact, editor:, role: 'technical', email: nil)
    create(:editor_contact, editor:, role: 'business', email: 'commerce@alpha.fr')
    create(:user, email: 'membre@alpha.fr', editor:)
    other_editor = create(:editor, name: 'Éditeur Bêta')
    create(:user, email: 'membre@beta.fr', editor: other_editor)
    calls(habilitation('101', delegated_to: editor, demandeur: 'maire@ville.fr'))
    calls(habilitation('102', delegated_to: other_editor, demandeur: 'maire@commune.fr'))

    show_usage

    expect(details_of('Éditeur Alpha').text(:all)).to include('commerce@alpha.fr')
    expect(details_of('Éditeur Alpha').text(:all)).not_to include('membre@alpha.fr', 'maire@ville.fr')
    expect(details_of('Éditeur Bêta').text(:all)).to include('membre@beta.fr')
    expect(details_of('Éditeur Bêta').text(:all)).not_to include('maire@commune.fr')
  end

  it 'flags an editor nobody can be reached at, and falls back to the requester of its habilitations' do
    calls(habilitation('101', delegated_to: editor, demandeur: 'maire@ville.fr'))

    show_usage

    expect(group_row('Éditeur Alpha')).to have_text('Injoignable')
    expect(details_of('Éditeur Alpha').text(:all)).to include('maire@ville.fr')
  end

  it 'lists a habilitation delegated to two editors under both, counting it once' do
    other_editor = create(:editor, name: 'Éditeur Bêta')
    create(:editor_contact, editor:, email: 'support@alpha.fr')
    create(:editor_contact, editor: other_editor, email: 'support@beta.fr')
    authorization_request = habilitation('101', delegated_to: editor, technique: 'dsi@ville.fr')
    create(:editor_delegation, editor: other_editor, authorization_request:)
    calls(authorization_request, count: 2)

    show_usage

    expect(page).to have_css('#callers-summary', text: /1 habilitation .* 3 personnes/)
    expect(details_of('Éditeur Alpha').text(:all)).to include('support@alpha.fr', 'dsi@ville.fr', 'n° 101')
    expect(details_of('Éditeur Bêta').text(:all)).to include('support@beta.fr', 'dsi@ville.fr', 'n° 101')
  end

  it 'lists a habilitation under the only one of its two editors that calls for it' do
    other_editor = create(:editor, name: 'Éditeur Bêta')
    authorization_request = habilitation('101', delegated_to: editor)
    create(:editor_delegation, editor: other_editor, authorization_request:)
    calls(authorization_request, token_id: create(:editor_token, editor: other_editor).id)
    calls(authorization_request, version: 'v4')

    show_usage

    expect(group_row('Éditeur Bêta')).to be_present
    expect(page).to have_no_text('Éditeur Alpha')
  end

  it 'lists a habilitation under its two editors when it also calls with its own token' do
    other_editor = create(:editor, name: 'Éditeur Bêta')
    authorization_request = habilitation('101', delegated_to: editor)
    create(:editor_delegation, editor: other_editor, authorization_request:)
    calls(authorization_request, token_id: create(:editor_token, editor: other_editor).id)
    calls(authorization_request, token_id: create(:token, authorization_request:).id)

    show_usage

    expect(group_row('Éditeur Bêta')).to be_present
    expect(group_row('Éditeur Alpha')).to be_present
  end

  it 'lists a habilitation under its remaining editor when the one that called lost its delegation' do
    other_editor = create(:editor, name: 'Éditeur Bêta')
    authorization_request = habilitation('101', delegated_to: editor)
    create(:editor_delegation, editor: other_editor, authorization_request:, revoked_at: 1.day.ago)
    calls(authorization_request, called_at: 2.days.ago, token_id: create(:editor_token, editor: other_editor).id)

    show_usage

    expect(group_row('Éditeur Alpha')).to be_present
    expect(page).to have_no_text('Éditeur Bêta')
  end

  it 'says for which habilitations nobody can be warned' do
    calls(create(:authorization_request, external_id: '101', status: 'validated'))
    calls(habilitation('102', technique: 'dsi@ville.fr'))

    show_usage

    expect(page).to have_css('#callers-unreachable', text: "1 habilitation n'a aucun contact connu")
    expect(details_of('Sans éditeur').find('tr', text: 'n° 101', visible: :all).text(:all)).to include('Injoignable')
    expect(details_of('Sans éditeur').all('tr', text: 'n° 102', visible: :all).map { |row| row.text(:all) }.join).not_to include('Injoignable')
  end

  it 'leaves the requester alone when one of the two editors can be reached' do
    other_editor = create(:editor, name: 'Éditeur Bêta')
    create(:editor_contact, editor: other_editor, email: 'support@beta.fr')
    authorization_request = habilitation('101', delegated_to: editor, demandeur: 'maire@ville.fr')
    create(:editor_delegation, editor: other_editor, authorization_request:)
    calls(authorization_request)

    show_usage

    expect(group_row('Éditeur Alpha')).to have_text('Injoignable')
    expect(page.text(:all)).to include('support@beta.fr')
    expect(page.text(:all)).not_to include('maire@ville.fr')
  end

  it 'counts once a person who is both an editor contact and the technical contact, whatever the case of the email' do
    create(:editor_contact, editor:, email: 'Support@Alpha.fr')
    calls(habilitation('101', delegated_to: editor, technique: 'support@alpha.fr'))

    show_usage

    expect(page).to have_css('#callers-summary', text: '1 personne')
    expect(group_row('Éditeur Alpha')).to have_text('1 personne Aucune personne', normalize_ws: true)
  end

  it 'shows no figure when a period could not be read, and lets the admin start again' do
    calls(habilitation('101'))
    periods_read = 0
    allow(AccessLog).to receive(:with_statement_timeout).and_wrap_original do |original, *args, &block|
      periods_read += 1
      periods_read == 3 ? raise(ActiveRecord::QueryCanceled) : original.call(*args, &block)
    end

    visit admin_version_usage_path(endpoint_uid:)
    expect { perform_enqueued_jobs(only: VersionUsageJob) }.to raise_error(ActiveRecord::QueryCanceled)
    visit admin_version_usage_path(endpoint_uid:)
    expect(page).to have_css('#usage-failed', text: "n'a pas abouti")
    expect(page).to have_no_link('n° 101')

    click_on 'Relancer le calcul'
    expect(page).to have_css('#usage-running')
    expect(find('turbo-frame#version-usage')[:src]).to eq(admin_version_usage_path(endpoint_uid:))
    show_usage

    expect(page).to have_link('n° 101', visible: :all)
  end

  it 'dates the last call in French time' do
    calls(habilitation('101'), called_at: 2.days.ago.in_time_zone('Europe/Paris').change(hour: 0, min: 30))

    show_usage

    expect(details_of('Sans éditeur').text(:all)).to include(I18n.l(2.days.ago.in_time_zone('Europe/Paris').to_date))
  end

  it 'keeps the sheet chosen while a computation ends', :js do
    calls(habilitation('101'))
    visit admin_version_migrations_path(endpoint_uid:)
    expect(page).to have_css('turbo-frame#version-usage[complete] #usage-running')
    find_by_id('endpoint_uid-value').click
    find('[role="option"]', text: 'Extrait RCS (v4)').click

    perform_enqueued_jobs(only: VersionUsageJob)

    expect(page).to have_css('#callers-summary', wait: 10)
    expect(page).to have_css('#endpoint_uid-value', text: 'Extrait RCS (v4)')
  end

  it 'announces the end of a computation only to the admin who waited for it', :js do
    calls(habilitation('101'))
    visit admin_version_migrations_path(endpoint_uid:)
    expect(page).to have_css('turbo-frame#version-usage[complete] #usage-running')
    perform_enqueued_jobs(only: VersionUsageJob)
    expect(page).to have_css('#usage-status', text: 'Calcul terminé', wait: 10)

    visit admin_version_migrations_path(endpoint_uid:)

    expect(page).to have_css('#callers-summary')
    expect(find_by_id('usage-status', visible: :all).text(:all)).to be_empty
  end

  it 'asks for a sheet when none is chosen' do
    visit admin_version_migrations_path
    click_on 'Afficher les usagers'

    expect(page).to have_css('.fr-error-text', text: 'Sélectionnez une fiche')
  end

  it 'is not found for a sheet without old version' do
    visit admin_version_migrations_path(endpoint_uid: 'insee/etablissements_v3')

    expect(page).to have_text(I18n.t('application_controller.error.record_not_found'))
    expect(page).to have_no_css('#callers, turbo-frame#version-usage')
  end

  it 'is closed to users who are not admins' do
    login_as(create(:user))
    visit admin_version_migrations_path(endpoint_uid:)

    expect(page).to have_current_path(root_path)
  end
end
