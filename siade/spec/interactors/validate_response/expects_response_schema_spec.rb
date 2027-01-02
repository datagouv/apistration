RSpec.describe ValidateResponse, '.expects_response_schema' do
  let(:sentry_events) { [] }
  let(:warnings) { sentry_events.select { |event| event[:level] == 'warning' }.pluck(:message) }

  before do
    allow(Sentry).to receive(:capture_message) { |message, **options| sentry_events << { message:, **options } }
    allow(Rails.logger).to receive(:warn)
  end

  describe 'on the quotient familial' do
    subject(:call) { CNAV::QuotientFamilialV2.call(params:, recipient: valid_siret) }

    let(:payload) { JSON.parse(read_payload_file('cnav/quotient_familial_v2/make_request_valid.json')) }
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
      stub_cnav_authenticate('quotient_familial_v2')
      stub_request(:get, cnav_url('quotient_familial_v2')).with(query: hash_including({})).to_return do
        { status: 200, body: payload.to_json, headers: { 'X-APISECU-FD' => '00810011' } }
      end
    end

    it 'reports nothing when the response is the expected one' do
      expect(call).to be_a_success
      expect(sentry_events).to be_empty
    end

    it 'accepts a birth date with an unknown day, or an empty one' do
      payload['allocataires'][0]['dateNaissance'] = '2012-04-00'
      payload['allocataires'][1]['dateNaissance'] = ''

      expect(call).to be_a_success
      expect(sentry_events).to be_empty
    end

    it 'reports a renamed field, under both names, and still answers the client' do
      payload['quotientFamilialMensuel'] = payload.delete('quotientFamilial')

      expect(call).to be_a_success
      expect(warnings).to contain_exactly(
        '[CNAF & MSA] Response does not match schema cnav/quotient_familial_v2: required at /quotientFamilial',
        '[CNAF & MSA] Response does not match schema cnav/quotient_familial_v2: unknown_field at /quotientFamilialMensuel'
      )
    end

    it 'reports a field of another type, and still answers the client' do
      payload['quotientFamilial'] = '2550'

      expect(call).to be_a_success
      expect(warnings).to contain_exactly('[CNAF & MSA] Response does not match schema cnav/quotient_familial_v2: type at /quotientFamilial')
    end

    it 'reports once a field added to every person of a list' do
      payload['allocataires'].each { |person| person['communeNaissance'] = 'LA ROCHELLE' }

      expect(call).to be_a_success
      expect(warnings).to contain_exactly('[CNAF & MSA] Response does not match schema cnav/quotient_familial_v2: unknown_field at /allocataires/*/communeNaissance')
    end

    it 'sends no value of the response, neither to Sentry nor to the logs' do
      logs = []
      allow(Rails.logger).to receive(:warn) { |message| logs << message.to_s }

      payload['allocataires'][0].merge!('nomNaissance' => ['DUPONTEL'], 'dateNaissance' => '31/12/1987', 'surnom' => 'BIBICHE')
      payload['12 RUE DES LILAS'] = 1
      payload['Élodie'] = 1
      call

      expect(warnings.size).to eq(4)
      expect(logs).to include(*warnings)
      expect([sentry_events, logs].to_s).not_to match(/DUPONTEL|1987|BIBICHE|LILAS|lodie/)
    end

    it 'groups each violation in its own Sentry issue' do
      payload.delete('quotientFamilial')
      call

      expect(sentry_events).to contain_exactly(hash_including(fingerprint: ['provider-response-schema', 'cnav/quotient_familial_v2', '/quotientFamilial', 'required']))
    end

    it 'reports the same violation once a day, however many calls' do
      payload.delete('quotientFamilial')

      2.times { CNAV::QuotientFamilialV2.call(params:, recipient: valid_siret) }
      expect(warnings.size).to eq(1)
    end

    it 'reports at most 10 violations of one response' do
      12.times { |index| payload["nouveauChamp#{index}"] = index }

      expect(call).to be_a_success
      expect(warnings.size).to eq(10)
    end

    it 'reports a missing field first when too many fields are unknown' do
      12.times { |index| payload["nouveauChamp#{index}"] = index }
      payload.delete('quotientFamilial')
      call

      expect(warnings).to include('[CNAF & MSA] Response does not match schema cnav/quotient_familial_v2: required at /quotientFamilial')
    end

    it 'reports an answer without any allocataire' do
      payload['allocataires'] = []

      expect(call).to be_a_success
      expect(warnings).to contain_exactly('[CNAF & MSA] Response does not match schema cnav/quotient_familial_v2: minItems at /allocataires')
    end

    it 'reports the missing field even when it then breaks the answer' do
      payload.delete('adresse')

      expect { call }.to raise_error(NoMethodError)
      expect(warnings).to contain_exactly('[CNAF & MSA] Response does not match schema cnav/quotient_familial_v2: required at /adresse')
    end

    it 'checks nothing when the provider answers an error' do
      stub_cnav_404('quotient_familial_v2', 'CNAF')

      expect(call).to be_a_failure
      expect(sentry_events).to be_empty
    end

    context 'when the check itself breaks' do
      before { allow(AppConfig).to receive(:fetch).and_call_original }

      it 'still answers the client when the schema is unreadable, and reports it once a day' do
        allow(AppConfig).to receive(:fetch).with('provider_response_schema:cnav/quotient_familial_v2').and_raise(JSON::ParserError, 'unexpected token')

        2.times { expect(CNAV::QuotientFamilialV2.call(params:, recipient: valid_siret)).to be_a_success }
        expect(sentry_events).to contain_exactly(level: 'error', message: '[CNAF & MSA] Response schema cnav/quotient_familial_v2 not checked (JSON::ParserError)')
      end
    end
  end

  describe 'on the INSEE etablissement' do
    subject(:call) { validator.call(response:, provider_name: 'INSEE') }

    let(:validator) { INSEE::Etablissement::ValidateResponse }
    let(:response) { instance_double(Net::HTTPOK, code: '200', body: payload.to_json) }
    let(:payload) { JSON.parse(read_payload_file('insee/partially_diffusible_etablissement_personne_morale.json')) }

    it 'reports nothing when the response is the expected one' do
      expect(call).to be_a_success
      expect(sentry_events).to be_empty
    end

    it 'reports nothing for a field we know but do not read, whatever it holds' do
      payload['etablissement']['adresse2Etablissement'] = { 'nouveau' => ['contenu'] }

      expect(call).to be_a_success
      expect(sentry_events).to be_empty
    end

    it 'reports nothing when INSEE does not know the administrative status of a past period' do
      past_period = payload['etablissement']['periodesEtablissement'].find { |period| period['dateFin'] }
      past_period['etatAdministratifEtablissement'] = nil

      expect(call).to be_a_success
      expect(sentry_events).to be_empty
    end

    it 'reports the missing etablissement of an empty answer' do
      expect(validator.call(provider_name: 'INSEE', response: instance_double(Net::HTTPOK, code: '200', body: '{"header":{}}'))).to be_a_success
      expect(warnings).to contain_exactly('[INSEE] Response does not match schema insee/etablissement: required at /etablissement')
    end

    {
      'a diffusion status we do not know, which would disclose a protected identity' => [%w[statutDiffusionEtablissement], 'X', 'enum'],
      'a diffusion status we do not know on the unite legale' => [%w[uniteLegale statutDiffusionUniteLegale], nil, 'enum'],
      'an administrative status we do not know' => [['periodesEtablissement', 0, 'etatAdministratifEtablissement'], 'active', 'enum'],
      'no administrative status on the current period, the one we serve' => [['periodesEtablissement', 0, 'etatAdministratifEtablissement'], nil, 'enum'],
      'an administrative status we do not know on the unite legale' => [%w[uniteLegale etatAdministratifUniteLegale], 'F', 'enum'],
      'an ESS code we do not know, served as false' => [%w[uniteLegale economieSocialeSolidaireUniteLegale], 'OUI', 'enum'],
      'an empty legal category' => [%w[uniteLegale categorieJuridiqueUniteLegale], '', 'pattern'],
      'a truncated siret' => [%w[siret], '1300250650001', 'pattern'],
      'a truncated siren' => [%w[siren], '13002506', 'pattern'],
      'a truncated NIC of the head office, served in a truncated siret' => [%w[uniteLegale nicSiegeUniteLegale], '1234', 'pattern'],
      'a date that does not exist' => [%w[dateCreationEtablissement], '0000-00-00', 'pattern']
    }.each do |description, (keys, value, rule)|
      it "reports #{description}" do
        *parents, field = ['etablissement', *keys]
        payload.dig(*parents)[field] = value

        expect(call).to be_a_success
        expect(warnings).to contain_exactly("[INSEE] Response does not match schema insee/etablissement: #{rule} at /etablissement/#{keys.join('/').sub('0', '*')}")
      end
    end

    it 'reports a second etablissement, since only the first one is served' do
      payload['etablissements'] = [payload.delete('etablissement')] * 2

      expect(call).to be_a_success
      expect(warnings).to contain_exactly('[INSEE] Response does not match schema insee/etablissement: maxItems at /etablissements')
    end

    it 'reports a nameless field' do
      payload['etablissement'][''] = 'contenu'

      expect(call).to be_a_success
      expect(warnings).to contain_exactly('[INSEE] Response does not match schema insee/etablissement: unknown_field at /etablissement/?')
    end

    it 'reports an etablissement without a current period, which breaks the answer' do
      payload['etablissement']['periodesEtablissement'].each { |period| period['dateFin'] = '2026-03-31' }

      expect(call).to be_a_success
      expect(warnings).to contain_exactly('[INSEE] Response does not match schema insee/etablissement: contains at /etablissement/periodesEtablissement')
    end

    context 'with the diffusable endpoints' do
      let(:validator) { INSEE::EtablissementDiffusable::ValidateResponse }

      it 'reports a missing field of the address' do
        payload['etablissement']['adresseEtablissement'].delete('codePostalEtablissement')

        expect(call).to be_a_success
        expect(warnings).to contain_exactly('[INSEE] Response does not match schema insee/etablissement: required at /etablissement/adresseEtablissement/codePostalEtablissement')
      end
    end
  end
end
