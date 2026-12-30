RSpec.describe ValidateResponse, '.expects_response_schema' do
  let(:sentry_events) { [] }
  let(:warnings) { sentry_events.select { |event| event[:level] == 'warning' }.pluck(:message) }

  before do
    allow(Sentry).to receive(:capture_message) { |message, **options| sentry_events << { message:, **options } }
    allow(Rails.logger).to receive(:warn)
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

    it 'reports the missing etablissement of an empty answer' do
      expect(validator.call(provider_name: 'INSEE', response: instance_double(Net::HTTPOK, code: '200', body: '{"header":{}}'))).to be_a_success
      expect(warnings).to contain_exactly('[INSEE] Response does not match schema insee/etablissement: required at /etablissement')
    end

    {
      'a diffusion status we do not know, which would disclose a protected identity' => [%w[statutDiffusionEtablissement], 'X', 'enum'],
      'a diffusion status we do not know on the unite legale' => [%w[uniteLegale statutDiffusionUniteLegale], nil, 'enum'],
      'an administrative status we do not know' => [['periodesEtablissement', 0, 'etatAdministratifEtablissement'], 'active', 'enum'],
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
