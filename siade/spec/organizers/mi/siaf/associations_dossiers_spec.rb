RSpec.describe MI::SIAF::AssociationsDossiers, type: :retriever_organizer do
  subject { described_class.call(params: { rna: siaf_association_rna_id }, operation_id: 'api_entreprise_v3_mi_siaf_associations_dossiers', recipient: '13002526500013') }

  before { allow(MonitoringService.instance).to receive(:track_with_added_context) }

  context 'when every filing carries the keys we read' do
    before { stub_siaf_association_dossiers }

    it 'serves the filings without warning' do
      expect(subject).to be_a_success
      expect(MonitoringService.instance).not_to have_received(:track_with_added_context)
    end
  end

  context 'when the hub stops sending a key we read, its decision date for instance' do
    before do
      payload = JSON.parse(read_payload_file('mi/siaf/associations_dossiers/valid.json'))
      payload['records'].each { |record| record.delete('decisionAt') }

      stub_siaf_association_dossiers(body: payload.to_json)
    end

    it 'still serves the filings, and warns which key is missing' do
      expect(subject).to be_a_success
      expect(subject.bundled_data.data.dossiers).to all(include(date_decision: nil))
      expect(MonitoringService.instance).to have_received(:track_with_added_context).with('warning', '[SIAF] Association filings without some expected keys', { rna: siaf_association_rna_id, missing_keys: ['decisionAt'] })
    end

    it 'warns once a day for the same missing keys, however many calls' do
      2.times { described_class.call(params: { rna: siaf_association_rna_id }, operation_id: 'api_entreprise_v3_mi_siaf_associations_dossiers', recipient: '13002526500013') }

      expect(MonitoringService.instance).to have_received(:track_with_added_context).once
    end
  end
end
