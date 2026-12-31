RSpec.describe 'Admin: security review', app: :api_entreprise do
  let(:admin) { create(:user, :admin) }
  let!(:habilitation) { create(:authorization_request, :validated, :with_demandeur, intitule: 'Portail des aides', external_id: '46238') }
  let!(:other) { create(:authorization_request, :validated, intitule: 'Gestion des bourses', external_id: '777') }

  before { login_as(admin) }

  def search(term)
    visit admin_security_reviews_path
    fill_in 'Rechercher par IP, numéro DataPass, email, SIRET ou intitulé', with: term
    click_on 'Rechercher'
  end

  def card(authorization_request)
    "##{dom_id(authorization_request)}"
  end

  def foreign_calls_listed?
    create(:daily_call_count, authorization_request: habilitation, ip: '198.51.100.20', country_code: 'DE') if DailyCallCount.in_window.none?

    SecurityReview.new('entreprise').entries.any? { |entry| entry.problem('foreign_calls') }
  end

  it 'takes an admin from a problem to its reason, its settings, then sets it aside for 3 months' do
    create(:daily_call_count, authorization_request: habilitation, ip: '198.51.100.20', country_code: 'DE', calls_count: 1)
    create(:daily_call_count, authorization_request: habilitation, calls_count: 39)

    visit admin_security_reviews_path
    click_on "Appels depuis l'étranger (1)"
    expect(page).to have_no_css(card(other))

    within(card(habilitation)) do
      expect(page).to have_text('DataPass #46238 · 40 appels en 90 jours')
      expect(page).to have_text(/1 appel hors de France sur 90 jours \(2,5[[:space:]]%\) : Allemagne/)
      expect(page).to have_link('Saisir les IP autorisées', href: admin_authorization_request_path(habilitation, onglet: 'securite', anchor: 'ip-autorisees'))
      click_on "Ignorer 3 mois Appels depuis l'étranger"
    end

    within('#ignore-security-problem-form') { click_on 'Ignorer 3 mois' }
    expect(page).to have_text('Le motif est obligatoire')

    fill_in 'Motif', with: 'Serveurs du client en Allemagne'
    expect { within('#ignore-security-problem-form') { click_on 'Ignorer 3 mois' } }.to change(AdminActivity, :count).by(1)

    expect(page).to have_css('button[aria-pressed="true"]', text: "Appels depuis l'étranger (0)")
    expect(AdminActivity.last).to have_attributes(
      name: 'authorization_request_security_problem_ignored', admin:, entity: habilitation,
      after_attributes: include('problem' => 'foreign_calls', 'reason' => 'Serveurs du client en Allemagne', 'known_facts' => ['DE'])
    )

    click_on 'Tous (2)'
    within(card(habilitation)) do
      expect(page).to have_no_text("Appels depuis l'étranger")
      expect(page).to have_text("Pas de liste d'IP : appels acceptés de partout")
    end
  end

  it 'marks the archived habilitation whose token still works' do
    habilitation.archive!

    visit admin_security_reviews_path

    expect(find(card(habilitation))).to have_css('.fr-badge', text: 'Archivée')
    expect(find(card(other))).to have_no_css('.fr-badge')
  end

  it 'lists the ignored problems, which an admin puts back in the list' do
    ignored = create(:ignored_security_problem, authorization_request: habilitation, admin:, known_facts: habilitation.tokens.ids)
    create(:ignored_security_problem, authorization_request: other, known_facts: [])
    create(:ignored_security_problem, authorization_request: create(:authorization_request, :validated, api: 'particulier'))

    visit admin_security_reviews_path(onglet: 'ignores', tri: 'appels')
    within('#security-review-ignores-panel') do
      expect(page).to have_css('tbody tr', count: 1)
      expect(page).to have_text('Portail des aides')
      expect(page).to have_text('Vu avec le client')
      expect(page).to have_text(admin.email)
      click_on 'Remettre dans la liste'
    end

    expect(page).to have_text("Ce problème n'est plus ignoré")
    expect(page).to have_css(card(habilitation))
    expect(page).to have_css('a[aria-current="true"]', text: "Trier par nombre d'appels")
    expect(IgnoredSecurityProblem.exists?(ignored.id)).to be(false)
    expect(AdminActivity.last).to have_attributes(
      name: 'authorization_request_security_problem_restored', admin:, entity: habilitation,
      before_attributes: include('problem' => 'no_ip_list', 'reason' => 'Vu avec le client')
    )
  end

  it 'asks to read again a finding that changed since the form was opened, then brings the problem back after 3 months' do
    create(:daily_call_count, authorization_request: habilitation, ip: '198.51.100.20', country_code: 'DE')
    visit new_admin_authorization_request_ignored_security_problem_path(habilitation, key: 'foreign_calls')
    create(:daily_call_count, authorization_request: habilitation, ip: '203.0.113.30', country_code: 'IE')

    fill_in 'Motif', with: 'Serveurs du client en Allemagne'
    within('#ignore-security-problem-form') { click_on 'Ignorer 3 mois' }
    expect(page).to have_text('Le constat a changé')
    expect(page).to have_text('Allemagne et Irlande')
    expect(IgnoredSecurityProblem.count).to eq(0)

    fill_in 'Motif', with: 'Serveurs du client en Allemagne et en Irlande'
    within('#ignore-security-problem-form') { click_on 'Ignorer 3 mois' }
    expect(foreign_calls_listed?).to be(false)
    Timecop.freeze(3.months.from_now - 1.day) { expect(foreign_calls_listed?).to be(false) }
    Timecop.freeze(3.months.from_now + 1.day) { expect(foreign_calls_listed?).to be(true) }
  end

  it 'shows the note of a flagged habilitation with its author, without letting it be ignored' do
    other.update!(needs_follow_up: true, follow_up_note: 'Revoir en janvier', suspended_at: 1.day.ago)
    create(:admin_activity, admin:, entity: other, name: 'authorization_request_follow_up_updated', before_attributes: { needs_follow_up: false }, after_attributes: { needs_follow_up: true })

    visit admin_security_reviews_path

    within(card(other)) do
      expect(page).to have_text('Revoir en janvier')
      expect(page).to have_text(admin.email)
      expect(page).to have_link('Modifier le suivi')
      expect(page).to have_no_link('Ignorer 3 mois')
    end

    visit new_admin_authorization_request_ignored_security_problem_path(other, key: 'follow_up')
    expect(page).to have_text("Ce problème n'est plus à traiter")
  end

  it 'searches by DataPass number, email, allowed IP or IP seen in the calls' do
    create(:authorization_request_security_settings, authorization_request: habilitation, allowed_ips: ['203.0.112.0/20'])
    create(:daily_call_count, authorization_request: habilitation, ip: '198.51.100.20')

    ['46238', habilitation.demandeur.email, '203.0.113.5', '198.51.100.20', '198.51.100.0/24'].each do |term|
      search(term)

      expect(page).to have_css(card(habilitation))
      expect(page).to have_no_css(card(other))
    end
  end

  it 'keeps the search and the filter from page to page' do
    create_list(:authorization_request, Kaminari.config.default_per_page, :validated, intitule: 'Gestion des stages')

    search('Gestion')
    click_on "Pas de liste d'IP (#{Kaminari.config.default_per_page + 1})"
    within('.fr-pagination') { click_on '2' }

    expect(page).to have_css('.security-review-card', count: 1)
    expect(page).to have_field('search', with: 'Gestion')
    expect(page).to have_css('button[aria-pressed="true"]', text: "Pas de liste d'IP")
  end

  it 'sorts by number of calls within a problem and a search, from page to page' do
    create_list(:authorization_request, Kaminari.config.default_per_page - 1, :validated, intitule: 'Gestion des stages')
    create(:daily_call_count, authorization_request: other, calls_count: 500)
    create(:daily_call_count, authorization_request: habilitation, calls_count: 9000)
    create(:daily_call_count, authorization_request: habilitation, ip: '198.51.100.20', country_code: 'DE', calls_count: 1)
    habilitation.update!(intitule: 'Gestion des aides')
    quiet = create(:authorization_request, :validated, intitule: 'Gestion des visas')
    create(:daily_call_count, authorization_request: quiet, country_code: 'DE', calls_count: 2)

    wide = create(:authorization_request, :validated, intitule: 'Gestion des prêts')
    create(:authorization_request_security_settings, authorization_request: wide, allowed_ips: ['203.0.112.0/20'])
    create(:daily_call_count, authorization_request: wide, calls_count: 8000)

    search('Gestion')
    expect(first('.security-review-card')).to have_text('9 001 appels', normalize_ws: true)
    click_on "Pas de liste d'IP (#{Kaminari.config.default_per_page + 2})"
    expect(all('.security-review-card h3').map(&:text).first(3)).to eq(['Gestion des aides', 'Gestion des visas', 'Gestion des bourses'])

    click_on "Trier par nombre d'appels"
    expect(all('.security-review-card h3').map(&:text).first(3)).to eq(['Gestion des aides', 'Gestion des bourses', 'Gestion des visas'])

    within('.fr-pagination') { click_on '2' }
    expect(page).to have_css('.security-review-card', count: 2)
    expect(page).to have_css('a[aria-current="true"]', text: "Trier par nombre d'appels")
    expect(page).to have_field('search', with: 'Gestion')
  end

  it 'shows the last page when the asked one no longer exists, and says where to look when nothing matches' do
    visit admin_security_reviews_path(page: 2)
    expect(page).to have_css('.security-review-card', count: 2)

    search('introuvable')
    expect(page).to have_text('0 habilitation à traiter')
    expect(page).to have_link('Chercher dans toutes les habilitations', href: admin_authorization_requests_path(search: 'introuvable'))
  end

  it 'lists the ongoing suspensions, even of a revoked habilitation, with their reason' do
    revoked = create(:authorization_request, :validated, intitule: 'Aides au logement')
    Admin::AuthorizationRequests::Suspend.call(authorization_request: revoked, reason: 'Jeton publié par erreur', admin:, namespace: 'entreprise')
    revoked.update!(status: 'revoked')

    visit admin_security_reviews_path(onglet: 'suspendues')

    within('#security-review-suspendues-panel') do
      expect(page).to have_css('tbody tr', count: 1)
      expect(page).to have_text('Jeton publié par erreur')
      expect(page).to have_text('revoked')
      expect(page).to have_text(admin.email)
      expect(page).to have_link('Réactiver', href: admin_authorization_request_path(revoked, onglet: 'securite', anchor: 'suspension'))
    end
  end

  it 'is refused to a user who is not an admin' do
    login_as(create(:user))

    visit admin_security_reviews_path

    expect(page).to have_current_path(root_path)
  end
end
