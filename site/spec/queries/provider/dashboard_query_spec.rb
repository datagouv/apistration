RSpec.describe Provider::DashboardQuery do
  subject(:query) { described_class.new(provider, filter) }

  let(:provider) { APIEntreprise::Provider.find('insee') }
  let(:filter) { Provider::DashboardFilter.new(provider, 'entreprise') }

  let(:insee_etablissements) { 'api_entreprise/v3_and_more/insee/etablissements' }
  let(:insee_unites) { 'api_entreprise/v3_and_more/insee/unites_legales' }
  let(:dgfip_chiffres) { 'api_entreprise/v3_and_more/dgfip/chiffres_affaires' }

  before do
    create(:access_log, controller: insee_etablissements, status: '200', api_version: 'v3', cached: false, duration: '500')
    create(:access_log, controller: insee_etablissements, status: '404', api_version: 'v3', cached: true, duration: '300')
    create(:access_log, controller: insee_etablissements, status: '502', api_version: 'v3', cached: false, duration: '700')
    create(:access_log, controller: insee_unites, status: '200', api_version: 'v3', cached: false, duration: '120')
    create(:access_log, controller: dgfip_chiffres, status: '200', api_version: 'v3', cached: false, duration: '100')
  end

  describe 'scope' do
    it 'restricts totals to controllers declared by INSEE fiches' do
      expect(query.total_calls).to eq(4)
    end

    it 'counts unique calls' do
      expect(query.unique_calls).to eq(4)
    end

    it 'counts cached calls' do
      expect(query.cached_calls).to eq(1)
    end

    it 'ignores filter.routes outside the provider scope (cross-provider leakage guard)' do
      foreign = Provider::DashboardFilter.new(provider, 'entreprise', routes: [dgfip_chiffres])
      expect(described_class.new(provider, foreign).total_calls).to eq(0)
    end

    it 'narrows when filter.routes intersects the provider scope' do
      narrow = Provider::DashboardFilter.new(provider, 'entreprise', routes: [insee_etablissements])
      expect(described_class.new(provider, narrow).total_calls).to eq(3)
    end

    it 'excludes calls outside the date range' do
      old = Provider::DashboardFilter.new(provider, 'entreprise', date_from: 2.months.ago.to_date, date_to: 2.months.ago.to_date)
      expect(described_class.new(provider, old).total_calls).to eq(0)
    end
  end

  describe 'success breakdown' do
    subject(:breakdown) { query.success_breakdown }

    it 'aggregates 200 / 404 / provider errors' do
      expect(breakdown).to include(success: 2, not_found: 1, errors: 1, total: 4)
    end

    [%w[v2 503], %w[v2 504], %w[v3 502], %w[v3 504], %w[v4 504]].each do |api_version, status|
      it "counts a #{api_version} #{status} as a provider error" do
        create(:access_log, controller: insee_etablissements, status:, api_version:, cached: false, duration: '900')
        expect(query.success_breakdown).to include(errors: 2, total: 5)
      end
    end
  end

  describe 'refused and unavailable calls' do
    let(:authorization_request) { create(:authorization_request, external_id: 'AR-CALLER', api: 'entreprise') }
    let(:token) { create(:token, authorization_request:) }

    before { create(:user_authorization_request_role, authorization_request:, role: 'demandeur') }

    [%w[v2 401], %w[v2 403], %w[v3 401], %w[v3 403], %w[v3 503], %w[v4 503]].each do |api_version, status|
      it "ignores a consumer which only received #{status} on #{api_version}" do
        expect { create(:access_log, controller: insee_etablissements, status:, api_version:, token:) }
          .not_to(change { dashboard_totals })
        expect(consumer_ids).not_to include('AR-CALLER')
      end
    end

    [%w[v2 503], %w[v2 504], %w[v3 200], %w[v3 404], %w[v3 409], %w[v3 422], %w[v3 429], %w[v3 502], %w[v3 504], ['v3', nil]].each do |api_version, status|
      it "counts a consumer which received #{status || 'no status'} on #{api_version}" do
        expect { create(:access_log, controller: insee_etablissements, status:, api_version:, token:) }
          .to change { dashboard_totals[:calls] }.by(1)
          .and change { dashboard_totals[:consumers] }.by(1)
        expect(consumer_ids).to include('AR-CALLER')
      end
    end

    it 'counts only the accepted calls of a consumer also refused' do
      create(:access_log, controller: insee_etablissements, status: '200', api_version: 'v3', token:)
      create(:access_log, controller: insee_etablissements, status: '403', api_version: 'v3', token:)

      expect(query.consumers_rows.find { |row| row[:external_id] == 'AR-CALLER' }).to include(total: 1)
    end

    def dashboard_totals
      fresh_query = described_class.new(provider, filter)
      { calls: fresh_query.total_calls, consumers: fresh_query.total_consumers }
    end

    def consumer_ids
      described_class.new(provider, filter).consumers_rows.pluck(:external_id)
    end
  end

  describe 'duration' do
    it 'computes the weighted mean of avg_duration' do
      # Successful (200/404) durations: 500, 300, 120 -> weighted mean = 306.66
      expect(query.avg_duration).to be_within(0.01).of((500 + 300 + 120) / 3.0)
    end

    it 'weights duration by call volume across rows' do
      Timecop.freeze(2.days.ago.beginning_of_day) do
        create_list(:access_log, 8, controller: insee_etablissements, status: '200', api_version: 'v3', cached: false, duration: '1000')
      end
      # 1 row: today, avg≈306.66 weight=3 ; 1 row: 2 days ago, avg=1000 weight=8
      # weighted mean = (306.66*3 + 1000*8) / 11 ≈ 810.9, well above the unweighted (≈653)
      expect(query.avg_duration).to be > 800
    end
  end

  describe 'evolution' do
    it 'returns one entry per bucket with all metrics' do
      result = query.evolution
      expect(result).to be_an(Array)
      expect(result.first.keys).to contain_exactly(:bucket, :total, :unique, :cached)
      expect(result.sum { |r| r[:total] }).to eq(4)
    end

    it 'evolution_success splits per status' do
      result = query.evolution_success
      expect(result.first.keys).to contain_exactly(:bucket, :success, :not_found, :errors)
    end

    it 'avg_duration_evolution returns weighted bucket means' do
      result = query.avg_duration_evolution
      expect(result).to be_present
      expect(result.first[:value]).to be_within(0.01).of((500 + 300 + 120) / 3.0)
    end
  end

  describe 'per endpoint' do
    it 'groups by full controller and labels with the fiche title' do
      rows = query.per_endpoint
      expect(rows.pluck(:endpoint)).to contain_exactly('Données établissement', 'Données unité légale')
      expect(rows.find { |r| r[:endpoint] == 'Données établissement' }).to include(total: 3, cached: 1)
    end

    it 'success_per_endpoint splits per fiche' do
      rows = query.success_per_endpoint
      etabs = rows.find { |r| r[:endpoint] == 'Données établissement' }
      expect(etabs).to include(success: 1, not_found: 1, errors: 1)
    end

    it 'avg_duration_per_endpoint computes weighted means per fiche' do
      rows = query.avg_duration_per_endpoint
      etabs = rows.find { |r| r[:endpoint] == 'Données établissement' }
      # Only 200 and 404 contribute: (500 + 300) / 2 = 400
      expect(etabs[:value]).to be_within(0.01).of(400.0)
    end

    it 'evolution_per_endpoint_series builds chart-ready hashes with chronological buckets' do
      Timecop.freeze(2.days.ago.beginning_of_day) do
        create(:access_log, controller: insee_etablissements, status: '200', api_version: 'v3', cached: false, duration: '200')
      end

      formatter = ->(b) { b.to_s }
      series = query.evolution_per_endpoint_series(:total, &formatter)
      etabs = series.find { |s| s[:label] == 'Données établissement' }
      expect(etabs[:points].size).to eq(2)
      expect(etabs[:points].map(&:first)).to eq(etabs[:points].map(&:first).sort)
    end
  end

  describe 'consumers / habilitations' do
    let(:user) { create(:user, email: 'demandeur@example.com') }
    let(:authorization_request) do
      create(:authorization_request, :with_organization,
        intitule: 'Mairie de X',
        external_id: 'AR-1',
        api: 'entreprise',
        siret: '13002526500013',
        scopes: ['unites_legales_etablissements_insee'],
        first_submitted_at: 1.day.ago,
        status: :validated)
    end

    before do
      create(:user_authorization_request_role, user: user, authorization_request: authorization_request, role: 'demandeur')
      token = create(:token, authorization_request: authorization_request, intitule: 'Mairie de X')
      create(:access_log,
        controller: insee_etablissements, status: '200', api_version: 'v3', cached: false, duration: '500',
        token: token)
    end

    it 'lists consumers with their authorization request and demandeur email' do
      consumer = query.consumers.find { |c| c[:external_id] == 'AR-1' }
      expect(consumer).to include(intitule: 'Mairie de X', email: 'demandeur@example.com', siret: '13002526500013')
      expect(consumer[:total]).to be_positive
    end

    it 'lists habilitations matching the provider scopes' do
      hab = query.habilitations.find { |h| h[:external_id] == 'AR-1' }
      expect(hab).to include(intitule: 'Mairie de X', email: 'demandeur@example.com', siret: '13002526500013')
      expect(hab[:scopes]).to include('unites_legales_etablissements_insee')
    end

    it 'narrows habilitations to scopes mapped to the selected routes' do
      create(:authorization_request, :with_organization,
        intitule: 'Unites only', external_id: 'AR-UNITES', api: 'entreprise',
        first_submitted_at: 1.day.ago,
        siret: '13002526500013', scopes: ['entreprises'], status: :validated)

      narrow = Provider::DashboardFilter.new(provider, 'entreprise', routes: [insee_etablissements])
      external_ids = described_class.new(provider, narrow).habilitations.pluck(:external_id)
      expect(external_ids).to include('AR-1')
      expect(external_ids).not_to include('AR-UNITES')
    end

    it 'returns no habilitation when the route filter excludes every provider controller' do
      foreign = Provider::DashboardFilter.new(provider, 'entreprise', routes: [dgfip_chiffres])
      expect(described_class.new(provider, foreign).habilitations).to be_empty
    end

    describe 'consumers_evolution' do
      it 'counts distinct token consumers per bucket' do
        result = query.consumers_evolution
        expect(result).to be_present
        expect(result.first.keys).to contain_exactly(:bucket, :value)
        expect(result.sum { |r| r[:value] }).to be_positive
      end
    end

    describe 'consumers_evolution_per_endpoint' do
      let(:provider) { APIEntreprise::Provider.find('insee') }
      let(:filter) { Provider::DashboardFilter.new(provider, 'entreprise') }

      it 'groups consumers by endpoint and bucket' do
        token2 = create(:token, authorization_request: authorization_request)
        create(:access_log, controller: insee_unites, status: '200', api_version: 'v3', cached: false, duration: '100', token: token2)

        result = query.consumers_evolution_per_endpoint
        expect(result).to be_present
        expect(result.first.keys).to contain_exactly(:endpoint, :bucket, :value)
        endpoints = result.pluck(:endpoint).uniq
        expect(endpoints.size).to be >= 2
      end
    end

    describe 'multiple_endpoints?' do
      it 'returns true when no route filter applied' do
        expect(query.multiple_endpoints?).to be true
      end

      it 'returns false when filtering on a single route' do
        narrow = Provider::DashboardFilter.new(provider, 'entreprise', routes: [insee_etablissements])
        expect(described_class.new(provider, narrow).multiple_endpoints?).to be false
      end
    end

    describe 'habilitations_evolution' do
      it 'counts validated habilitations per bucket, ignoring revoked' do
        authorization_request.update!(validated_at: 3.days.ago)
        create(:authorization_request,
          intitule: 'Revoked',
          external_id: 'AR-REVOKED',
          api: 'entreprise',
          siret: '13002526500013',
          scopes: ['unites_legales_etablissements_insee'],
          validated_at: 2.days.ago,
          status: :revoked)

        result = query.habilitations_evolution
        expect(result.sum { |r| r[:value] }).to eq(1)
      end

      it 'excludes habilitations validated outside the date range' do
        authorization_request.update!(validated_at: 2.months.ago)
        expect(query.habilitations_evolution).to be_empty
      end
    end

    it 'excludes habilitations submitted outside the date range' do
      authorization_request.update!(first_submitted_at: 2.months.ago)
      expect(query.habilitations.pluck(:external_id)).not_to include('AR-1')
    end

    it 'excludes draft and archived habilitations' do
      create(:authorization_request,
        intitule: 'Draft',
        external_id: 'AR-DRAFT',
        api: 'entreprise',
        siret: '13002526500013',
        scopes: ['unites_legales_etablissements_insee'],
        status: :draft)
      expect(query.habilitations.pluck(:external_id)).not_to include('AR-DRAFT')
    end

    it 'narrows habilitations to the selected statuses' do
      create(:authorization_request,
        intitule: 'Refused',
        external_id: 'AR-REFUSED',
        api: 'entreprise',
        siret: '13002526500013',
        scopes: ['unites_legales_etablissements_insee'],
        first_submitted_at: 1.day.ago,
        status: :refused)

      filtered = Provider::DashboardFilter.new(provider, 'entreprise', statuses: ['refused'])
      external_ids = described_class.new(provider, filtered).habilitations.pluck(:external_id)

      expect(external_ids).to include('AR-REFUSED')
      expect(external_ids).not_to include('AR-1')
    end

    it 'counts only habilitations matching the selected statuses' do
      create(:authorization_request,
        intitule: 'Refused',
        external_id: 'AR-REFUSED',
        api: 'entreprise',
        siret: '13002526500013',
        scopes: ['unites_legales_etablissements_insee'],
        first_submitted_at: 1.day.ago,
        status: :refused)

      filtered = Provider::DashboardFilter.new(provider, 'entreprise', statuses: ['refused'])

      expect(described_class.new(provider, filtered).total_habilitations).to eq(1)
    end
  end

  describe 'consumers cumulative evolution' do
    let(:provider) { APIParticulier::Provider.find('cnav') }
    let(:filter) { Provider::DashboardFilter.new(provider, 'particulier') }
    let(:qf_controller) { 'api_particulier/v3_and_more/cnav/quotient_familial_with_civility' }

    it 'counts each token only once even if active across multiple buckets' do
      token_a = create(:token)
      token_b = create(:token)

      Timecop.freeze(5.days.ago) do
        create(:access_log, controller: qf_controller, status: '200', api_version: 'v3', cached: false, duration: '100', token: token_a)
        create(:access_log, controller: qf_controller, status: '200', api_version: 'v3', cached: false, duration: '100', token: token_b)
      end

      create(:access_log, controller: qf_controller, status: '200', api_version: 'v3', cached: false, duration: '100', token: token_a)

      cumulative = query.consumers_cumulative_evolution
      expect(cumulative.last[:value]).to eq(2)
    end

    it 'grows when a genuinely new consumer appears in a later bucket' do
      token_a = create(:token)
      token_b = create(:token)

      Timecop.freeze(5.days.ago) do
        create(:access_log, controller: qf_controller, status: '200', api_version: 'v3', cached: false, duration: '100', token: token_a)
      end

      create(:access_log, controller: qf_controller, status: '200', api_version: 'v3', cached: false, duration: '100', token: token_b)

      cumulative = query.consumers_cumulative_evolution
      expect(cumulative.last[:value]).to eq(2)
      expect(cumulative.first[:value]).to eq(1)
    end
  end

  describe 'legacy endpoint aggregation' do
    let(:provider) { APIParticulier::Provider.find('cnav') }
    let(:filter) { Provider::DashboardFilter.new(provider, 'particulier') }
    let(:current_qf) { 'api_particulier/v3_and_more/cnav/quotient_familial_with_civility' }
    let(:legacy_qf) { 'api_particulier/v2/cnav/quotient_familial_v2' }

    before do
      create(:access_log, controller: current_qf, status: '200', api_version: 'v3', cached: false, duration: '100')
      create(:access_log, controller: legacy_qf, status: '200', api_version: 'v2', cached: false, duration: '200')
    end

    it 'counts once per endpoint a consumer calling both versions of a fiche' do
      token = create(:token)
      create(:access_log, controller: current_qf, status: '200', api_version: 'v3', cached: false, duration: '100', token:)
      create(:access_log, controller: legacy_qf, status: '200', api_version: 'v2', cached: false, duration: '100', token:)

      rows = query.consumers_evolution_per_endpoint.select { |r| r[:endpoint].include?('Quotient familial') }

      expect(rows.sum { |r| r[:value] }).to eq(3)
    end

    it 'counts a fiche and its legacy version as a single endpoint' do
      narrow = Provider::DashboardFilter.new(provider, 'particulier', routes: [current_qf])

      expect(described_class.new(provider, narrow).multiple_endpoints?).to be false
    end

    it 'includes v2 calls when filtering on the v3 controller' do
      narrow = Provider::DashboardFilter.new(provider, 'particulier', routes: [current_qf])
      expect(described_class.new(provider, narrow).total_calls).to eq(2)
    end

    it 'labels v2 calls with the v3 endpoint title' do
      rows = query.per_endpoint
      titles = rows.pluck(:endpoint)
      expect(titles.uniq.count { |t| t.include?('Quotient familial') }).to eq(1)
    end

    it 'merges v2 and v3 into a single row in per_endpoint' do
      rows = query.per_endpoint.select { |r| r[:endpoint].include?('Quotient familial') }
      expect(rows.size).to eq(1)
      expect(rows.first[:total]).to eq(2)
    end

    it 'merges v2 and v3 in success_per_endpoint' do
      rows = query.success_per_endpoint.select { |r| r[:endpoint].include?('Quotient familial') }
      expect(rows.size).to eq(1)
      expect(rows.first[:success]).to eq(2)
    end

    it 'merges v2 and v3 in avg_duration_per_endpoint' do
      rows = query.avg_duration_per_endpoint.select { |r| r[:endpoint].include?('Quotient familial') }
      expect(rows.size).to eq(1)
      expect(rows.first[:value]).to be_within(0.01).of(150.0)
    end

    it 'merges v2 and v3 in evolution_per_endpoint' do
      rows = query.evolution_per_endpoint(:total).select { |r| r[:endpoint].include?('Quotient familial') }
      expect(rows.size).to eq(1)
      expect(rows.first[:value]).to eq(2)
    end
  end

  describe 'legacy endpoint of another provider' do
    let(:dgfip_tva) { 'api_entreprise/v3_and_more/dgfip/tva' }
    let(:vies) { 'api_entreprise/v3_and_more/european_commission/vies' }
    let(:vies_title) { APIEntreprise::Endpoint.find('commission_europeenne/numero_tva').title }

    before do
      create(:access_log, controller: dgfip_tva, status: '200', api_version: 'v3', cached: false, duration: '100')
      create(:access_log, controller: vies, status: '200', api_version: 'v3', cached: false, duration: '100')
      create(:access_log, controller: vies, status: '200', api_version: 'v3', cached: false, duration: '100')
    end

    it 'does not show the European Commission VIES traffic on the DGFiP TVA number' do
      provider = APIEntreprise::Provider.find('dgfip')
      narrow = Provider::DashboardFilter.new(provider, 'entreprise', routes: [dgfip_tva])

      expect(described_class.new(provider, narrow).total_calls).to eq(1)
    end

    it 'keeps the VIES traffic under its own endpoint on the all providers dashboard' do
      provider = Provider::All.new('entreprise')
      rows = described_class.new(provider, Provider::DashboardFilter.new(provider, 'entreprise')).per_endpoint

      expect(rows.find { |row| row[:endpoint] == vies_title }[:total]).to eq(2)
    end
  end

  describe 'endpoint callable through several modalities' do
    let(:provider) { APIParticulier::Provider.find('cnous') }
    let(:filter) { Provider::DashboardFilter.new(provider, 'particulier') }
    let(:with_civility) { 'api_particulier/v3_and_more/cnous/etudiant_boursier_with_civility' }
    let(:with_ine) { 'api_particulier/v3_and_more/cnous/etudiant_boursier_with_ine' }
    let(:with_france_connect) { 'api_particulier/v3_and_more/cnous/etudiant_boursier_with_france_connect' }

    before do
      create(:access_log, controller: with_civility, status: '200', api_version: 'v3', cached: false, duration: '100')
      create(:access_log, controller: with_ine, status: '200', api_version: 'v3', cached: false, duration: '100')
      create(:access_log, controller: with_ine, status: '404', api_version: 'v3', cached: false, duration: '100')
      create(:access_log, controller: with_france_connect, status: '502', api_version: 'v3', cached: false, duration: '100')
    end

    it 'counts the calls made by INE and FranceConnect, not only by identity' do
      expect(query.total_calls).to eq(4)
    end

    it 'keeps the calls of every modality when filtering on the fiche' do
      narrow = Provider::DashboardFilter.new(provider, 'particulier', routes: [with_civility])

      expect(described_class.new(provider, narrow).total_calls).to eq(4)
    end

    it 'gathers the calls of every modality under the fiche title' do
      expect(query.per_endpoint).to contain_exactly(include(endpoint: 'Statut étudiant boursier', total: 4))
    end

    it 'splits success, not found and provider errors over every modality' do
      expect(query.success_breakdown).to include(success: 2, not_found: 1, errors: 1)
    end

    it 'counts once per endpoint a consumer calling by identity and by INE' do
      token = create(:token)
      create(:access_log, controller: with_civility, status: '200', api_version: 'v3', cached: false, duration: '100', token:)
      create(:access_log, controller: with_ine, status: '200', api_version: 'v3', cached: false, duration: '100', token:)

      expect(query.consumers_evolution_per_endpoint).to contain_exactly(include(endpoint: 'Statut étudiant boursier', value: 5))
    end

    it 'counts the endpoint once, whatever its number of modalities' do
      expect(query.multiple_endpoints?).to be false
    end

    it 'compares the modalities, identity first, on the calls that reached the provider' do
      create(:access_log, controller: with_ine, status: '422', api_version: 'v3', cached: false, duration: '100')

      expect(query.success_per_modality).to match([
        include(modality: 'civility', total: 1, success: 1, not_found: 0, errors: 0),
        include(modality: 'ine', total: 2, success: 1, not_found: 1, errors: 0),
        include(modality: 'france_connect', total: 1, success: 0, not_found: 0, errors: 1)
      ])
    end

    it 'leaves the API v2 calls, which carry no modality, out of the comparison' do
      create(:access_log, controller: 'api_particulier/v2/cnous/student_scholarship', status: '200', api_version: 'v2', cached: false, duration: '100')

      expect(query.total_calls).to eq(5)
      expect(query.success_per_modality.sum { |row| row[:total] }).to eq(4)
    end
  end

  describe 'comparison of modalities over several endpoints' do
    let(:provider) { APIParticulier::Provider.find('cnav') }
    let(:filter) { Provider::DashboardFilter.new(provider, 'particulier') }
    let(:quotient_familial) { 'api_particulier/v3_and_more/cnav/quotient_familial' }
    let(:prime_activite) { 'api_particulier/v3_and_more/cnav/prime_activite' }

    before do
      create(:access_log, controller: "#{quotient_familial}_with_civility", status: '200', api_version: 'v3', cached: false, duration: '100')
      create(:access_log, controller: "#{quotient_familial}_with_france_connect", status: '404', api_version: 'v3', cached: false, duration: '100')
      create(:access_log, controller: "#{prime_activite}_with_civility", status: '404', api_version: 'v3', cached: false, duration: '100')
    end

    it 'sums each modality over the endpoints' do
      expect(query.success_per_modality).to match([
        include(modality: 'civility', total: 2, success: 1, not_found: 1),
        include(modality: 'france_connect', total: 1, success: 0, not_found: 1)
      ])
    end

    it 'details each modality of each endpoint, even without any call' do
      rows = query.success_per_endpoint_and_modality.map { |row| row.values_at(:endpoint, :modality, :total) }

      expect(rows).to include(
        ['Quotient familial CAF & MSA', 'civility', 1],
        ['Quotient familial CAF & MSA', 'france_connect', 1],
        ["Statut prime d'activité", 'civility', 1],
        ["Statut prime d'activité", 'france_connect', 0]
      )
      expect(rows).to eq(rows.sort_by { |endpoint, modality, _| [endpoint, %w[civility france_connect].index(modality)] })
    end

    it 'keeps to the endpoints selected in the filter' do
      narrow = Provider::DashboardFilter.new(provider, 'particulier', routes: ["#{prime_activite}_with_civility"])

      expect(described_class.new(provider, narrow).success_per_endpoint_and_modality.map { |row| row.values_at(:endpoint, :modality, :total) }).to eq([
        ["Statut prime d'activité", 'civility', 1],
        ["Statut prime d'activité", 'france_connect', 0]
      ])
    end
  end

  describe 'provider whose endpoints have a single modality' do
    let(:provider) { APIParticulier::Provider.find('education_nationale') }
    let(:filter) { Provider::DashboardFilter.new(provider, 'particulier') }

    it 'has no modality to compare' do
      create(:access_log, controller: 'api_particulier/v3_and_more/men/scolarites_with_civility', status: '200', api_version: 'v3', cached: false, duration: '100')

      expect(query.total_calls).to eq(1)
      expect(query.success_per_modality).to be_empty
    end
  end

  describe 'excluded controllers' do
    it 'ignores ping/uptime traffic' do
      create(:access_log, controller: 'uptime', status: '200', api_version: 'v3', cached: false, duration: '10')
      create(:access_log, controller: 'ping', status: '200', api_version: 'v3', cached: false, duration: '10')
      expect(query.total_calls).to eq(4)
    end
  end
end
