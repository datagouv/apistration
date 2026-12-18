require 'rails_helper'

RSpec.describe Organization do
  it 'has a valid factory' do
    expect(build(:organization)).to be_valid
    expect(build(:organization, :with_insee_payload, siret: '13002526500013')).to be_valid
  end

  describe 'INSEE payload accessors' do
    subject(:organization) { build(:organization, insee_payload:) }

    context 'with a complete payload' do
      subject(:organization) { build(:organization, :with_insee_payload, siret: '13002526500013') }

      it 'extracts the values' do
        expect(organization.denomination).to eq('DIRECTION INTERMINISTERIELLE DU NUMERIQUE')
        expect(organization.code_commune_etablissement).to be_present
        expect(organization.code_postal_etablissement).to be_present
      end
    end

    [
      ['an empty payload', {}],
      ['a payload without etablissement', { 'header' => {} }],
      ['a payload without unite legale nor adresse', { 'etablissement' => {} }],
      ['a payload whose etablissement is not a hash', { 'etablissement' => 'oops' }],
      ['a payload which is a string', '<html>Maintenance - INSEE</html>']
    ].each do |description, payload|
      context "with #{description}" do
        let(:insee_payload) { payload }

        it 'returns nil instead of raising' do
          expect(organization.denomination).to be_nil
          expect(organization.code_commune_etablissement).to be_nil
          expect(organization.code_postal_etablissement).to be_nil
        end
      end
    end
  end

  describe 'INSEE state of the establishment' do
    subject(:organization) { build(:organization, siret: '21750001600019', insee_payload: { 'etablissement' => { 'siret' => payload_siret, 'periodesEtablissement' => periods } }) }

    let(:payload_siret) { '21750001600019' }
    let(:periods) { [{ 'etatAdministratifEtablissement' => 'A', 'dateDebut' => '2008-01-01' }] }

    it 'is open only when INSEE says it is active' do
      expect(organization.insee_state).to eq('open')
    end

    context 'when INSEE gives no administrative state' do
      let(:periods) { [{}] }

      it 'is unknown, never open' do
        expect(organization.insee_state).to eq('unknown')
      end
    end

    context 'when the current period is unreadable, before an older open one' do
      let(:periods) { [nil, { 'etatAdministratifEtablissement' => 'A' }] }

      it 'is unknown, never open' do
        expect(organization.insee_state).to eq('unknown')
      end
    end

    context 'when the payload describes another establishment' do
      let(:payload_siret) { '13002526500013' }

      it 'is unknown, never open' do
        expect(organization.insee_state).to eq('unknown')
      end
    end

    context 'when it closed, then went through later periods while still closed' do
      let(:periods) do
        [
          { 'etatAdministratifEtablissement' => 'F', 'dateDebut' => '2010-12-25' },
          { 'etatAdministratifEtablissement' => 'F', 'dateDebut' => '2005-12-31' },
          { 'etatAdministratifEtablissement' => 'A', 'dateDebut' => '1990-01-01' }
        ]
      end

      it 'is closed since the period where it closed, not the latest one' do
        expect(organization).to have_attributes(insee_state: 'closed', insee_closed_on: Date.new(2005, 12, 31))
      end
    end

    context 'when it closed on a date INSEE does not give' do
      let(:periods) { [{ 'etatAdministratifEtablissement' => 'F', 'dateDebut' => '' }] }

      it 'is closed, without a date' do
        expect(organization).to have_attributes(insee_state: 'closed', insee_closed_on: nil)
      end
    end

    context 'when INSEE does not know it anymore' do
      before { organization.insee_not_found = true }

      it 'is not found, whatever the payload kept' do
        expect(organization.insee_state).to eq('not_found')
      end
    end
  end
end
