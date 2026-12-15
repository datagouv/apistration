require 'rails_helper'

RSpec.describe OpenAPISchemaToExample, type: :service do
  describe '#perform' do
    subject { described_class.new(schema).perform }

    let(:endpoint) { APIEntreprise::Endpoint.find(api_entreprise_example_uid) }
    let(:schema) { endpoint.send(:response_schema) }

    it { is_expected.to eq(JSON.parse(Rails.root.join('spec/fixtures/insee_unite_legale_example.json').read)) }

    context 'with a null and a false example' do
      let(:schema) do
        {
          'type' => 'object',
          'properties' => {
            'fin' => { 'type' => 'string', 'format' => 'date', 'example' => nil, 'nullable' => true },
            'en_cours' => { 'type' => 'boolean', 'example' => false }
          }
        }
      end

      it 'shows them as documented, not the type default' do
        expect(subject).to eq('fin' => nil, 'en_cours' => false)
      end
    end
  end
end
