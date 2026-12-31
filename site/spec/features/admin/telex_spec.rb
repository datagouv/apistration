RSpec.describe 'Admin: telex of sensitive actions', app: :api_entreprise do
  let(:admin) { create(:user, :admin) }
  let(:applicant) { create(:user, :demandeur) }
  let(:authorization_request) { create(:authorization_request, :with_demandeur, demandeur: applicant, api: 'entreprise', status: 'validated') }
  let!(:token) { create(:token, authorization_request:) }

  def telex_rows
    visit '/admin'
    listed_rows
  end

  def listed_rows
    all('.telex-entry').map(&:text)
  end

  it 'shows on the dashboard the token a user displayed' do
    login_as(applicant)
    visit token_path(id: token.id)

    login_as(admin)

    expect(telex_rows).to contain_exactly(
      a_string_including(applicant.email, 'Usager', 'Jeton affiché', "DataPass ##{authorization_request.external_id}", token.id)
    )
    expect(TelexEntry.sole.namespace).to eq('entreprise')
  end

  it 'shows the token, logs the event for the CISRT and alerts Sentry when the telex cannot be written' do
    logstash_output = StringIO.new
    failure = ActiveRecord::StatementInvalid.new('telex_entries is gone')
    login_as(applicant)
    allow(LogStasher).to receive(:logger).and_return(Logger.new(logstash_output))
    allow(TelexEntry).to receive(:create!).and_raise(failure)
    allow(Sentry).to receive(:capture_exception)

    visit token_path(id: token.id)

    expect(page.html).to include(token.rehash)
    expect(logstash_output.string.lines.flat_map { |line| JSON.parse(line)['security_events'] }.compact).to contain_exactly(
      include('event' => 'token.api_token.revealed', 'actor' => include('email' => applicant.email))
    )
    expect(Sentry).to have_received(:capture_exception).with(failure)
  end

  it 'shows on the dashboard the last ten actions, the latest first' do
    (1..12).to_a.shuffle.each { |n| create(:telex_entry, author_email: "auteur-#{n}@example.com", created_at: n.hours.ago) }
    login_as(admin)

    expect(telex_rows).to match((1..10).map { |n| a_string_including("auteur-#{n}@example.com") })
  end

  it 'tells a refused action from a successful one' do
    create(:telex_entry, author_email: 'refuse@example.com', details: { outcome: 'denied', reason: 'expired' })
    create(:telex_entry, author_email: 'reussi@example.com')
    login_as(admin)

    expect(telex_rows.grep(/refusé/i)).to contain_exactly(a_string_including('refuse@example.com'))
  end

  it 'shows the former addresses of an editor token next to the new ones' do
    create(:telex_entry, event_name: 'token.ip_allowlist.changed', target: { type: 'editor_token', id: SecureRandom.uuid, editor_name: 'Editeur' }, details: {
      previous_allowed_ips: ['198.51.100.1'], allowed_ips: ['198.51.100.2']
    })
    login_as(admin)

    expect(telex_rows.sole).to include('IP autorisées : 198.51.100.1 → 198.51.100.2')
  end

  it 'shows the whole change of a setting, however long' do
    ips = (1..12).map { |n| "198.51.100.#{n}" }
    create(:telex_entry, event_name: 'access.authorization_request_security.changed', details: {
      changed_settings: %w[allowed_ips allow_foreign_ips],
      before: { allowed_ips: ips, allow_foreign_ips: false },
      after: { allowed_ips: ips.first(11), allow_foreign_ips: true }
    })
    login_as(admin)

    expect(telex_rows.sole).to include(
      "IP autorisées : #{ips.join(', ')} → #{ips.first(11).join(', ')}",
      'Appels hors de France acceptés : non → oui'
    )
  end

  it 'shows a suspension with its reason as typed, even one that starts like a date' do
    draft_id = SecureRandom.uuid
    create(:telex_entry, event_name: 'habilitation.authorization_request.reactivated', target: { type: 'authorization_request', id: draft_id }, details: {
      reason: '2026-13-01T10:00 incident clos', suspended_at: '2026-12-01T10:00:00.000+01:00'
    })
    login_as(admin)

    expect(telex_rows.sole).to include('Motif : 2026-13-01T10:00 incident clos', 'Suspendue le : 01/12/2026 à 10h00', "Habilitation : #{draft_id}")
  end

  it 'shows on the dashboard an action of an admin' do
    login_as(admin)
    visit admin_users_path
    within("##{dom_id(applicant)}") { click_on dom_id(applicant, :impersonate) }
    page.driver.post(stop_impersonating_admin_users_path)

    expect(telex_rows).to contain_exactly(
      a_string_including(admin.email, 'Administrateur', "Fin de connexion en tant qu'utilisateur"),
      a_string_including(admin.email, 'Administrateur', "Connexion en tant qu'utilisateur", applicant.email)
    )
  end

  it 'leaves the actions of the other API out of the dashboard and of the full telex' do
    create(:telex_entry, namespace: 'particulier', author_email: 'particulier@example.com')
    create(:telex_entry, namespace: 'entreprise', author_email: 'entreprise@example.com')
    login_as(admin)

    expect(telex_rows).to contain_exactly(a_string_including('entreprise@example.com'))

    click_on 'Voir tout le telex'

    expect(page).to have_current_path(admin_telex_entries_path)
    expect(listed_rows).to contain_exactly(a_string_including('entreprise@example.com'))
  end

  it 'filters the full telex by action, role and author' do
    create(:telex_entry, author_email: 'alice@example.com')
    create(:telex_entry, author_email: 'bob@example.com', author_role: 'editor')
    create(:telex_entry, author_email: 'chloe@example.com', event_name: 'token.api_token.shared')
    login_as(admin)

    { 'Action' => 'Jeton partagé par lien magique', "Rôle de l'auteur" => 'Éditeur' }.zip(%w[chloe bob]).each do |(filter, choice), author|
      visit admin_telex_entries_path
      select choice, from: filter
      click_on 'Filtrer'

      expect(listed_rows).to contain_exactly(a_string_including("#{author}@example.com"))
    end

    visit admin_telex_entries_path
    fill_in "Email de l'auteur", with: 'alice'
    click_on 'Filtrer'

    expect(listed_rows).to contain_exactly(a_string_including('alice@example.com'))

    fill_in "Email de l'auteur", with: 'personne'
    click_on 'Filtrer'

    expect(page).to have_text('Aucune action ne correspond à ces filtres.')
  end

  it 'is closed to a user who is not an admin' do
    login_as(applicant)

    [admin_dashboard_path, admin_telex_entries_path].each do |path|
      visit path

      expect(page).to have_current_path(root_path, ignore_query: true)
    end
  end
end
