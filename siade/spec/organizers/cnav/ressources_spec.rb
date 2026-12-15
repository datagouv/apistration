RSpec.describe CNAV::Ressources, type: :retriever_organizer do
  subject(:organizer) { described_class.call(params:, recipient:) }

  let(:recipient) { valid_siret }
  let(:params) do
    {
      nom_naissance: 'CHAMPION',
      prenoms: ['JEAN-PASCAL'],
      annee_date_naissance: 1980,
      mois_date_naissance: 6,
      jour_date_naissance: 12,
      sexe_etat_civil: 'M',
      code_cog_insee_pays_naissance: '99100',
      code_cog_insee_commune_naissance: '17300',
      request_id: SecureRandom.uuid
    }
  end

  before do
    stub_cnav_authenticate('ressources')
  end

  context 'when the person has resources over the period' do
    before { stub_cnav_ressources }

    it { is_expected.to be_a_success }

    it 'merges the net social and net fiscal totals month by month, whatever their order' do
      expect(organizer.bundled_data.data.totaux_mensuels).to eq(
        [
          {
            mois: '2025-01',
            net_social: { revenus_activite: 1250.1, revenus_remplacement: 480, prestations_sociales: 120, total: 1850.1 },
            net_fiscal: { revenus_activite: 1320.55, revenus_remplacement: 500, prestations_sociales: 0, total: 1820.55 }
          },
          {
            mois: '2025-02',
            net_social: { revenus_activite: 1250.1, revenus_remplacement: 0, prestations_sociales: 120, total: 1370.1 },
            net_fiscal: { revenus_activite: 1320.55, revenus_remplacement: 0, prestations_sociales: 0, total: 1320.55 }
          },
          {
            mois: '2025-03',
            net_social: { revenus_activite: 1300, revenus_remplacement: 0, prestations_sociales: 120, total: 1420 },
            net_fiscal: { revenus_activite: 1374.2, revenus_remplacement: 0, prestations_sociales: 0, total: 1374.2 }
          }
        ]
      )
    end

    it 'splits the resources by type, payer by payer' do
      data = organizer.bundled_data.data

      expect(data.revenus_activite.first[:payeur]).to eq(nom: 'Entreprise Exemple', siret: '39929935300011')
      expect(data.revenus_activite.first[:montants_mensuels].last).to eq(mois: '2025-03', net_social: 1300, net_fiscal: 1374.2)
      expect(data.revenus_remplacement.first[:payeur][:nom]).to eq('France Travail')
      expect(data.prestations_sociales.first[:montants_mensuels].first).to eq(mois: '2025-01', net_social: nil, net_fiscal: 120)
    end

    it 'lists the months of a payer in chronological order' do
      expect(organizer.bundled_data.data.revenus_activite.first[:montants_mensuels].pluck(:mois)).to eq(%w[2025-01 2025-02 2025-03])
    end

    it 'gives the period covered, up to the last day of its last month' do
      expect(organizer.bundled_data.data.periode).to eq(date_debut: '2025-01-01', date_fin: '2025-03-31')
    end
  end

  context 'when the person has no resources over the period' do
    before { stub_cnav_ressources(fixture: 'make_request_without_ressources') }

    it 'returns four empty lists and a period without dates, which the provider does not give' do
      data = organizer.bundled_data.data

      expect([data.totaux_mensuels, data.revenus_activite, data.revenus_remplacement, data.prestations_sociales]).to all(eq([]))
      expect(data.periode).to eq(date_debut: nil, date_fin: nil)
    end
  end

  [
    ['an empty body', {}],
    ['a body wrapped in another key', { synthese: { statutRestitution: 'DONNEES_RESTITUEES' } }],
    ['another restitution status', JSON.parse(read_payload_file('cnav/ressources/make_request_valid.json')).merge('statutRestitution' => 'AUCUNE_DONNEE')],
    ['restituted data without start of period', JSON.parse(read_payload_file('cnav/ressources/make_request_valid.json')).tap { |body| body['totauxMontants'].delete('dateDebut') }],
    ['restituted data without end of period', JSON.parse(read_payload_file('cnav/ressources/make_request_valid.json')).tap { |body| body['totauxMontants'].delete('dateFin') }],
    ['restituted data without the net social totals', JSON.parse(read_payload_file('cnav/ressources/make_request_valid.json')).tap { |body| body['totauxMontants'].delete('montantsNetSocialParAnnee') }],
    ['no resource status yet resources listed', JSON.parse(read_payload_file('cnav/ressources/make_request_without_ressources.json')).merge('ressources' => JSON.parse(read_payload_file('cnav/ressources/make_request_valid.json'))['ressources'])],
    ['no resource status yet monthly totals', JSON.parse(read_payload_file('cnav/ressources/make_request_without_ressources.json')).tap { |body| body['totauxMontants'] = JSON.parse(read_payload_file('cnav/ressources/make_request_valid.json'))['totauxMontants'].except('dateDebut', 'dateFin') }],
    ['restituted data without any resource list', JSON.parse(read_payload_file('cnav/ressources/make_request_valid.json')).except('ressources')],
    ['restituted data without the net fiscal totals', JSON.parse(read_payload_file('cnav/ressources/make_request_valid.json')).tap { |body| body['totauxMontants'].delete('montantsNetFiscalParAnnee') }],
    ['a resource type we do not know', JSON.parse(read_payload_file('cnav/ressources/make_request_valid.json')).tap { |body| body['ressources'][0]['type'] = 'REVIND' }]
  ].each do |description, body|
    context "when the gateway answers 200 with #{description}" do
      before { stub_cnav_ressources_error(status: 200, body: body.to_json) }

      it 'answers an unknown provider response rather than a person without resources' do
        expect(organizer.errors).to include(instance_of(ProviderUnknownError))
      end
    end
  end

  context 'when the gateway cannot identify the person' do
    before { stub_cnav_ressources_error(status: 404, body: read_payload_file('cnav/404-identity-not-found.json')) }

    it { is_expected.to be_a_failure }

    it 'returns the unidentified person error, as the other CNAV routes' do
      expect(organizer.errors.first).to have_attributes(class: ProviderUnprocessableEntityError, reason: :unidentified_person)
    end
  end

  context 'when the gateway answers 404 with another error code' do
    before { stub_cnav_ressources_error(status: 404, body: { errorCode: 40_400, error: 'Ressource introuvable' }.to_json) }

    it 'answers an unknown provider response' do
      expect(organizer.errors).to include(instance_of(ProviderUnknownError))
    end
  end

  context 'when the gateway refuses our access token' do
    before { stub_cnav_ressources_error(status: 401, body: { errorCode: 40_101, error: 'Token invalide' }.to_json) }

    it { is_expected.to be_a_failure }

    it 'answers an unknown provider response, never a 401 to the client' do
      expect(organizer.errors).to include(instance_of(ProviderUnknownError))
    end
  end

  context 'when the gateway rejects the civility' do
    before { stub_cnav_ressources_error(status: 400, body: { errorCode: 40_003, error: "Format du nom de naissance ou du nom d'usage erroné" }.to_json) }

    it 'returns the rejected civility error' do
      expect(organizer.errors.first).to have_attributes(class: ProviderUnprocessableEntityError, reason: :rejected_civility)
    end
  end

  context 'with invalid params' do
    let(:params) { super().merge(sexe_etat_civil: 'invalid') }

    it { is_expected.to be_a_failure }
  end
end
