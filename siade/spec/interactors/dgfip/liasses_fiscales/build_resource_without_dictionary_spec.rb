RSpec.describe DGFIP::LiassesFiscales::BuildResourceWithoutDictionary, type: :build_resource do
  describe '.call' do
    subject(:builder) { described_class.call(response:) }

    let(:response) do
      instance_double(Net::HTTPOK, body:)
    end

    let(:resource) { builder.bundled_data.data }

    describe 'real payload' do
      before do
        mock_valid_dgfip_liasse_fiscale(valid_siren(:liasse_fiscale), 2017)
      end

      let(:body) { DGFIP::ADELIE::LiasseFiscale::MakeRequest.call(params:).response.body }
      let(:params) do
        {
          siren: valid_siren(:liasse_fiscale),
          user_id: valid_dgfip_user_id,
          request_id: SecureRandom.uuid,
          year: 2017
        }
      end

      it { expect(resource).to be_a(Resource) }

      it { expect(resource.to_h).to match(a_hash_including(:declarations, :obligations_fiscales)) }

      it 'has no-nil values and at least one value in each entries' do
        resource.declarations.each do |declaration|
          declaration[:donnees].each do |data|
            expect(data[:valeurs]).not_to include(nil)
            expect(data[:valeurs]).not_to be_empty
          end
        end
      end

      it 'one obligations fiscales entries' do
        expect(resource.obligations_fiscales.count).to eq(1)
      end
    end

    describe 'with a payload which has repeated entries' do
      let(:payload_name) { 'one_obligation_fiscale' }

      let(:body) { extract_dgfip_liasses_fiscales_payload(payload_name).to_json }

      describe 'non repeated entries' do
        it 'creates an array for values with the value' do
          example_data_with_repeated_entries = resource.declarations.find do |declaration|
            declaration[:numero_imprime] == '2033A'
          end

          data = example_data_with_repeated_entries[:donnees].find do |datum|
            datum[:code_nref] == '304330'
          end

          expect(data[:valeurs]).to eq(['11111'])
        end
      end

      describe 'repeated entries' do
        it 'creates an array for values with all values ordered' do
          example_data_with_repeated_entries = resource.declarations.find do |declaration|
            declaration[:numero_imprime] == '2033F'
          end

          data = example_data_with_repeated_entries[:donnees].find do |datum|
            datum[:code_nref] == '304816'
          end

          expect(data[:valeurs]).to eq(%w[75001 75002])
        end

        describe 'when there is non-following values in indiceRepetition' do
          it 'adds nil in missing values' do
            example_data_with_repeated_entries = resource.declarations.find do |declaration|
              declaration[:numero_imprime] == '2033F'
            end

            data = example_data_with_repeated_entries[:donnees].find do |datum|
              datum[:code_nref] == '905895'
            end

            expect(data[:valeurs]).to eq(['71', nil, '73'])
          end
        end
      end
    end

    describe 'when a repeatable field is filled only once' do
      let(:body) do
        payload = extract_dgfip_liasses_fiscales_payload('one_obligation_fiscale')
        payload['declarations'].first['imprime']['donnees'] = donnees
        payload.to_json
      end

      let(:valeurs) { resource.declarations.first[:donnees].first[:valeurs] }
      let(:donnee) { { 'code_nref' => '304859', 'valeurs' => { 'indiceRepetition' => '2', 'valeur' => '110001013' } } }

      context 'when the form holds other fields' do
        let(:donnees) { [donnee, { 'code_nref' => '309323', 'valeur' => '100' }] }

        it 'keeps the value at the position given by the provider' do
          expect(valeurs).to eq([nil, '110001013'])
        end
      end

      context 'when it is the only field of the form' do
        let(:donnees) { donnee }

        it 'keeps the value at the position given by the provider' do
          expect(valeurs).to eq([nil, '110001013'])
        end
      end
    end

    describe 'with a payload which has repeated obligations fiscales' do
      let(:payload_name) { 'two_obligations_fiscales' }

      let(:body) { extract_dgfip_liasses_fiscales_payload(payload_name).to_json }

      it 'has multiple obligations fiscales entries' do
        expect(resource.obligations_fiscales.count).to eq(2)
      end
    end
  end
end
