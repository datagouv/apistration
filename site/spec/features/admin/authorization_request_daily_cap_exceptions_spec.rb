RSpec.describe 'Admin: daily cap exceptions of an habilitation', app: :api_entreprise do
  let(:admin) { create(:user, :admin) }
  let(:authorization_request) { create(:authorization_request, :with_demandeur, external_id: '46238', siret: '12000032800019') }

  def within_daily_cap(&)
    within('#plafond-journalier', &)
  end

  def fill_exception(scope:, limit:, starts_on:, ends_on:, reason:, comment: nil)
    within_daily_cap do
      select scope, from: 'Plafond relevé'
      fill_in 'Appels par jour', with: limit
      fill_in 'Début', with: starts_on
      fill_in 'Fin', with: ends_on
      select reason, from: 'Raison'
      fill_in 'Commentaire', with: comment if comment
    end
  end

  def add_exception
    within_daily_cap { click_on "Ajouter l'exception" }
  end

  before do
    login_as(admin)
    visit admin_authorization_request_path(authorization_request, onglet: 'securite')
  end

  it 'raises the cap of an endpoint over a dated window, for a reason, traced in the admin journal' do
    starts_on = 1.month.from_now.to_date
    ends_on = 3.months.from_now.to_date
    fill_exception(scope: 'v3_insee_etablissements (défaut : 2 000)', limit: '50000', starts_on: starts_on.iso8601, ends_on: ends_on.iso8601, reason: 'Campagne nationale')

    expect { add_exception }.to change(AdminActivity, :count).by(1)

    expect(authorization_request.daily_cap_exceptions.sole).to have_attributes(
      scope: 'api_entreprise_v3_insee_etablissements', daily_limit: 50_000,
      starts_on:, ends_on:, reason: 'campagne_nationale'
    )
    expect(AdminActivity.last).to have_attributes(name: 'daily_cap_exception_granted', admin:, entity: authorization_request)
    within_daily_cap do
      expect(page).to have_text('50 000')
      expect(page).to have_text('Campagne nationale')
    end
  end

  it 'refuses the reason « Autre » without a comment, keeping what the admin typed' do
    fill_exception(scope: 'Total, tous endpoints (défaut : 3)', limit: '20000', starts_on: '2027-01-04', ends_on: '2027-01-31', reason: 'Autre (commentaire obligatoire)')

    expect { add_exception }.not_to change(AdminActivity, :count)

    expect(authorization_request.daily_cap_exceptions).to be_empty
    within_daily_cap do
      expect(page).to have_css('.fr-error-text', text: 'doit être rempli(e)')
      expect(page).to have_field('Appels par jour', with: '20000')
    end
  end

  it 'refuses a permanent exception: a window of more than a year' do
    fill_exception(scope: 'Total, tous endpoints (défaut : 3)', limit: '20000', starts_on: '2027-01-04', ends_on: '2028-02-01', reason: 'Service à fort volume (parcours usager national ou territorial)')
    add_exception

    expect(authorization_request.daily_cap_exceptions).to be_empty
  end

  it 'refuses an exception that does not raise the default cap, keeping the form' do
    fill_exception(scope: 'v3_insee_etablissements (défaut : 2 000)', limit: '2000', starts_on: '2027-01-04', ends_on: '2027-01-31', reason: 'Campagne nationale')
    add_exception

    expect(authorization_request.daily_cap_exceptions).to be_empty
    within_daily_cap { expect(page).to have_text('doit dépasser le plafond par défaut (2000)') }
  end

  it 'offers only the endpoints of the API of the habilitation' do
    within_daily_cap do
      expect(page).to have_select('Plafond relevé', with_options: ['v3_insee_etablissements (défaut : 2 000)'])
      expect(page).to have_no_select('Plafond relevé', with_options: ['v3_cnav_quotient_familial_with_civility (défaut : 5 000)'])
    end
  end

  context 'when the habilitation has exceptions' do
    let!(:current) { create(:daily_cap_exception, authorization_request:, scope: 'api_entreprise_total', daily_limit: 12_000, starts_on: 1.day.ago, ends_on: 1.month.from_now) }

    before do
      create(:daily_cap_exception, authorization_request:, scope: 'api_entreprise_total', daily_limit: 99_000, starts_on: 2.months.ago, ends_on: 2.days.ago)
      visit admin_authorization_request_path(authorization_request, onglet: 'securite')
    end

    it 'lists the current ones, not the ended ones' do
      within_daily_cap do
        expect(page).to have_text('12 000')
        expect(page).to have_no_text('99 000')
      end
    end

    it 'withdraws one, traced in the admin journal' do
      expect { within("##{ActionView::RecordIdentifier.dom_id(current)}") { click_on 'Retirer' } }.to change(AdminActivity, :count).by(1)

      expect(DailyCapException.exists?(current.id)).to be(false)
      expect(AdminActivity.last).to have_attributes(name: 'daily_cap_exception_withdrawn', entity: authorization_request)
    end
  end
end
