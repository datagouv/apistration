RSpec.describe 'Admin: security review', app: :api_entreprise do
  let(:admin) { create(:user, :admin) }
  let!(:habilitation) { create(:authorization_request, :validated, :with_demandeur, intitule: 'Portail des aides', external_id: '46238') }
  let!(:other) { create(:authorization_request, :validated, intitule: 'Gestion des bourses', external_id: '777') }

  before { login_as(admin) }

  def search(term)
    visit admin_security_reviews_path
    fill_in 'Rechercher par IP, numéro DataPass ou email', with: term
    click_on 'Rechercher'
  end

  def card(authorization_request)
    "##{dom_id(authorization_request)}"
  end

  def foreign_calls_listed?
    create(:calling_ip, authorization_request: habilitation, ip: '198.51.100.20', country_code: 'DE') if CallingIp.in_window.none?

    SecurityReview.new('entreprise').entries.any? { |entry| entry.point('foreign_calls') }
  end

  it 'takes an admin from a problem to its reason, its settings, then sets it aside for 3 months' do
    create(:calling_ip, authorization_request: habilitation, ip: '198.51.100.20', country_code: 'DE', calls_count: 1)
    create(:calling_ip, authorization_request: habilitation, calls_count: 39)

    visit admin_security_reviews_path
    click_on 'IP étrangère (1)'
    expect(page).to have_no_css(card(other))

    within(card(habilitation)) do
      expect(page).to have_text('DataPass #46238 · 40 appels en 90 jours')
      expect(page).to have_text(/1 appel hors de France sur 90 jours \(2,5[[:space:]]%\) : Allemagne/)
      expect(page).to have_link('Saisir les IP autorisées', href: admin_authorization_request_path(habilitation, onglet: 'securite', anchor: 'ip-autorisees'))
      click_on "Ignorer 3 mois Appels depuis l'étranger"
    end

    within('#ignore-security-point-form') { click_on 'Ignorer 3 mois' }
    expect(page).to have_text('Le motif est obligatoire')

    fill_in 'Motif', with: 'Serveurs du client en Allemagne'
    expect { within('#ignore-security-point-form') { click_on 'Ignorer 3 mois' } }.to change(AdminActivity, :count).by(1)

    expect(page).to have_css('button[aria-pressed="true"]', text: 'IP étrangère (0)')
    expect(AdminActivity.last).to have_attributes(
      name: 'authorization_request_security_point_ignored', admin:, entity: habilitation,
      after_attributes: include('point' => 'foreign_calls', 'reason' => 'Serveurs du client en Allemagne', 'known_facts' => ['DE'])
    )

    click_on 'Tous (2)'
    within(card(habilitation)) do
      expect(page).to have_no_text("Appels depuis l'étranger")
      expect(page).to have_text("Appels acceptés depuis n'importe quelle IP")
    end
  end

  it 'lists the ignored points, which an admin puts back in the list' do
    ignored = create(:ignored_security_point, authorization_request: habilitation, admin:, known_facts: habilitation.tokens.ids)
    create(:ignored_security_point, authorization_request: other, known_facts: [])
    create(:ignored_security_point, authorization_request: create(:authorization_request, :validated, api: 'particulier'))

    visit admin_security_reviews_path(onglet: 'ignores')
    within('#security-review-ignores-panel') do
      expect(page).to have_css('tbody tr', count: 1)
      expect(page).to have_text('Portail des aides')
      expect(page).to have_text('Vu avec le client')
      expect(page).to have_text(admin.email)
      click_on 'Remettre dans la liste'
    end

    expect(page).to have_text('Point remis dans la liste')
    expect(page).to have_css(card(habilitation))
    expect(IgnoredSecurityPoint.exists?(ignored.id)).to be(false)
    expect(AdminActivity.last).to have_attributes(
      name: 'authorization_request_security_point_restored', admin:, entity: habilitation,
      before_attributes: include('point' => 'no_ip_list', 'reason' => 'Vu avec le client')
    )
  end

  it 'asks to read again a finding that changed since the form was opened, then brings the point back after 3 months' do
    create(:calling_ip, authorization_request: habilitation, ip: '198.51.100.20', country_code: 'DE')
    visit new_admin_authorization_request_ignored_security_point_path(habilitation, key: 'foreign_calls')
    create(:calling_ip, authorization_request: habilitation, ip: '203.0.113.30', country_code: 'IE')

    fill_in 'Motif', with: 'Serveurs du client en Allemagne'
    within('#ignore-security-point-form') { click_on 'Ignorer 3 mois' }
    expect(page).to have_text('Le constat a changé')
    expect(page).to have_text('Allemagne et Irlande')
    expect(IgnoredSecurityPoint.count).to eq(0)

    fill_in 'Motif', with: 'Serveurs du client en Allemagne et en Irlande'
    within('#ignore-security-point-form') { click_on 'Ignorer 3 mois' }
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

    visit new_admin_authorization_request_ignored_security_point_path(other, key: 'follow_up')
    expect(page).to have_text("Ce point n'est plus à traiter")
  end

  it 'searches by DataPass number, email, allowed IP or IP seen in the calls' do
    create(:authorization_request_security_settings, authorization_request: habilitation, allowed_ips: ['203.0.112.0/20'])
    create(:calling_ip, authorization_request: habilitation, ip: '198.51.100.20')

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
