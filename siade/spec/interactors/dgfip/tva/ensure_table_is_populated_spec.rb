RSpec.describe DGFIP::TVA::EnsureTableIsPopulated, type: :interactor do
  subject(:result) { described_class.call(response:, provider_name: 'DGFIP - TVA', errors: []) }

  let(:response) { instance_double(Net::HTTPOK, code: '200', body: filtered_body) }
  let(:filtered_body) { { data: [], meta: { total: 0 } }.to_json }
  let(:probe_url) { %r{#{DGFIP::TVA::MakeRequest::BASE_URL}/api/resources/#{DGFIP::TVA::MakeRequest::RESOURCE_ID}/data/\?.*page_size=1} }

  before { allow(Rails).to receive(:cache).and_return(ActiveSupport::Cache::MemoryStore.new) }

  context 'when the SIREN has a TVA number' do
    let(:filtered_body) { { data: [{ vat_no: '72217500016' }], meta: { total: 1 } }.to_json }

    it { is_expected.to be_a_success }

    it 'does not check the size of the table' do
      result

      expect(WebMock).not_to have_requested(:get, probe_url)
    end
  end

  context 'when the SIREN is absent and the table is empty' do
    before { stub_dgfip_tva_table_size(0) }

    it { is_expected.to be_a_failure }
    its(:errors) { is_expected.to contain_exactly(an_instance_of(DGFIPTVAError)) }

    it 'checks the table again on the next call, to recover as soon as data.gouv fixes it' do
      2.times { described_class.call(response:, provider_name: 'DGFIP - TVA', errors: []) }

      expect(WebMock).to have_requested(:get, probe_url).twice
    end
  end

  context 'when the table recovers while data.gouv nginx still caches the empty answer of the probe' do
    let(:probed_dates) { [] }

    before do
      stub_request(:get, probe_url).to_return do |request|
        probed_dates << request.uri.query_values['issued_date__greater']
        { status: 200, body: { data: [], meta: { total: 0 } }.to_json }
      end
    end

    after { Timecop.return }

    it 'probes a new URL every minute, so the stale answer cannot outlive the recovery by more than a minute' do
      Timecop.freeze(Time.utc(2026, 12, 11, 10, 0, 0)) { described_class.call(response:, provider_name: 'DGFIP - TVA', errors: []) }
      Timecop.freeze(Time.utc(2026, 12, 11, 10, 1, 0)) { described_class.call(response:, provider_name: 'DGFIP - TVA', errors: []) }

      expect(probed_dates.uniq.size).to eq(2)
    end
  end

  context 'when the SIREN is absent from a populated table' do
    before { stub_dgfip_tva_table_size(4_864_386) }

    it 'lets the response validation render the not found' do
      expect(result).to be_a_success
    end

    it 'remembers the table is populated, so real not founds do not double the load on tabular-api' do
      2.times { described_class.call(response:, provider_name: 'DGFIP - TVA', errors: []) }

      expect(WebMock).to have_requested(:get, probe_url).once
    end

    it 'checks the table again two minutes later, so an outage starting meanwhile does not cache false 404s for long' do
      Timecop.freeze(Time.utc(2026, 12, 11, 10, 0, 0)) { described_class.call(response:, provider_name: 'DGFIP - TVA', errors: []) }
      Timecop.freeze(Time.utc(2026, 12, 11, 10, 2, 0)) { described_class.call(response:, provider_name: 'DGFIP - TVA', errors: []) }

      expect(WebMock).to have_requested(:get, probe_url).twice
    ensure
      Timecop.return
    end
  end

  context 'when the check of the table fails' do
    before { stub_request(:get, probe_url).to_timeout }

    it 'lets the response validation render the not found' do
      expect(result).to be_a_success
    end

    it 'warns the team that the empty table detection is blind' do
      allow(MonitoringService.instance).to receive(:track)

      result

      expect(MonitoringService.instance).to have_received(:track).with('warning', /Empty table check failed/, anything)
    end
  end

  context 'when the check of the table answers an error' do
    before { stub_request(:get, probe_url).to_return(status: 500) }

    it 'warns the team that the empty table detection is blind' do
      allow(MonitoringService.instance).to receive(:track)

      expect(result).to be_a_success
      expect(MonitoringService.instance).to have_received(:track).with('warning', /HTTP 500/, anything)
    end
  end

  context 'when the check of the table answers an unexpected body' do
    before { stub_request(:get, probe_url).to_return(status: 200, body: 'not json') }

    it { is_expected.to be_a_success }

    it 'warns the team that the empty table detection is blind' do
      allow(MonitoringService.instance).to receive(:track)

      result

      expect(MonitoringService.instance).to have_received(:track).with('warning', /Empty table check failed/, anything)
    end
  end

  context 'when the filtered response is not JSON' do
    let(:filtered_body) { 'not json' }

    it 'leaves it to the response validation' do
      expect(result).to be_a_success
    end
  end

  context 'with mocked data' do
    subject(:result) { described_class.call(provider_name: 'DGFIP - TVA') }

    before { allow(Rails.env).to receive(:staging?).and_return(true) }

    it { is_expected.to be_a_success }
  end
end
