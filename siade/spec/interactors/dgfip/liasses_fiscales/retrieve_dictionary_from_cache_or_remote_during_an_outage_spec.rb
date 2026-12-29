RSpec.describe DGFIP::LiassesFiscales::RetrieveDictionaryFromCacheOrRemote, 'during an outage', type: :interactor do
  def dictionary_of(year)
    described_class.call(
      params: { year:, user_id: SecureRandom.uuid, request_id: SecureRandom.uuid }
    )
  end

  def local_dictionary(year)
    JSON.parse(Rails.root.join("config/dgfip/dictionnaires/#{year}.json").read)['dictionnaire']
  end

  def stub_dictionary_endpoint
    stub_request(:get, %r{#{Siade.credentials[:dgfip_apim_base_url]}/adelie/v1/dictionnaire})
  end

  def stub_token_endpoint
    stub_request(:post, "#{Siade.credentials[:dgfip_apim_base_url]}/token")
  end

  def cache_of_another_process
    ActiveSupport::Cache.lookup_store(
      :redis_cache_store,
      Rails.application.config_for(:cache_redis).merge(namespace: "another_process_#{SecureRandom.uuid}")
    )
  end

  let(:unpublished_year) { 2042 }
  let(:remote_entry) { { 'numero_imprime' => 'only-served-by-dgfip', 'millesimes' => { 'declaration' => [{ 'code_nref' => '1' }] } } }
  let(:remote_answer) { { status: 200, body: { dictionnaire: [remote_entry] }.to_json } }

  before do
    Timecop.freeze(Time.zone.local(2026, 12, 29, 10))
    mock_dgfip_authenticate
  end

  after { Timecop.return }

  describe 'when DGFIP stops answering' do
    let!(:dictionary_endpoint) { stub_dictionary_endpoint.to_timeout }

    it 'serves the local dictionary to the first request' do
      expect(dictionary_of(2022).dictionary).to eq(local_dictionary(2022))
      expect(dictionary_endpoint).to have_been_requested.once
    end

    it 'serves the next requests from local dictionaries without calling DGFIP, whatever the year' do
      dictionary_of(2022)

      expect(dictionary_of(2022).dictionary).to eq(local_dictionary(2022))
      expect(dictionary_of(2021).dictionary).to eq(local_dictionary(2021))
      expect(dictionary_endpoint).to have_been_requested.once
    end

    it 'fails as unavailable, without calling DGFIP, for a year without local dictionary' do
      dictionary_of(2022)

      expect(dictionary_of(unpublished_year).errors).to contain_exactly(an_instance_of(ProviderUnavailable))
      expect(dictionary_endpoint).to have_been_requested.once
    end

    it 'calls DGFIP again after 5 minutes, even if requests kept coming meanwhile' do
      dictionary_of(2022)

      Timecop.freeze(4.minutes.from_now) { dictionary_of(2022) }
      expect(dictionary_endpoint).to have_been_requested.once

      Timecop.freeze(6.minutes.from_now) { dictionary_of(2022) }
      expect(dictionary_endpoint).to have_been_requested.twice
    end
  end

  describe 'when DGFIP is back after an outage' do
    it 'serves the DGFIP dictionary and keeps it for 24 hours' do
      dictionary_endpoint = stub_dictionary_endpoint.to_timeout.then.to_return(remote_answer)
      dictionary_of(2022)

      Timecop.freeze(6.minutes.from_now) { expect(dictionary_of(2022).dictionary).to include(remote_entry) }
      Timecop.freeze(23.hours.from_now) { expect(dictionary_of(2022).dictionary).to include(remote_entry) }

      expect(dictionary_endpoint).to have_been_requested.twice

      Timecop.freeze(25.hours.from_now) { dictionary_of(2022) }
      expect(dictionary_endpoint).to have_been_requested.times(3)
    end
  end

  describe 'when a dictionary was cached before the outage' do
    it 'keeps serving it during the outage' do
      stub_dictionary_endpoint.to_return(remote_answer).then.to_timeout
      dictionary_of(2022)
      dictionary_of(2021)

      expect(dictionary_of(2022).dictionary).to include(remote_entry)
    end
  end

  describe 'monitoring of an outage' do
    it 'reports it once, not at each request served meanwhile' do
      stub_dictionary_endpoint.to_timeout
      allow(MonitoringService.instance).to receive(:track_with_added_context)

      dictionary_of(2022)
      dictionary_of(2021)

      expect(MonitoringService.instance).to have_received(:track_with_added_context).with('warning', any_args).once
      expect(MonitoringService.instance).to have_received(:track_with_added_context)
        .with('warning', /DGFIP dictionaries unavailable/, { year: 2022, errors: ['03002'] })
    end
  end

  describe 'when DGFIP answers but the local file cannot be read' do
    it 'keeps calling DGFIP for the other years' do
      dictionary_endpoint = stub_dictionary_endpoint.to_return(remote_answer)
      allow(File).to receive(:read).and_call_original
      allow(File).to receive(:read).with(Rails.root.join('config/dgfip/dictionnaires/2022.json')).and_raise(Errno::EBADF)

      expect { dictionary_of(2022) }.to raise_error(Errno::EBADF)
      dictionary_of(2021)

      expect(dictionary_endpoint).to have_been_requested.twice
    end
  end

  describe 'failures which count as an outage' do
    {
      'an internal error' => { status: 500 },
      'an unavailable service' => { status: 503 },
      'a rejected token' => { status: 401 },
      'an error sent as a success' => { status: 200, body: { erreur: { code: 303_001, message: 'Runtime Error' } }.to_json },
      'an unreadable page' => { status: 200, body: '<html>maintenance</html>' }
    }.each do |failure, answer|
      it "stops calling DGFIP after #{failure}" do
        dictionary_endpoint = stub_dictionary_endpoint.to_return(answer)

        dictionary_of(2022)
        dictionary_of(2021)

        expect(dictionary_endpoint).to have_been_requested.once
      end
    end

    it 'stops calling DGFIP after an authentication timeout' do
      authentication_endpoint = stub_token_endpoint.to_timeout

      dictionary_of(2022)
      dictionary_of(2021)

      expect(authentication_endpoint).to have_been_requested.once
    end

    it 'stops calling DGFIP after a token refused as a bad request' do
      authentication_endpoint = stub_token_endpoint.to_return(status: 400, body: { error: 'invalid_client' }.to_json)

      expect(dictionary_of(2022).dictionary).to eq(local_dictionary(2022))
      dictionary_of(2021)

      expect(authentication_endpoint).to have_been_requested.once
    end

    it 'serves the local dictionary after a timeout while the token was already obtained' do
      authentication_endpoint = stub_token_endpoint
        .to_return(status: 200, body: { access_token: 'bearer_token', expires_in: 3600 }.to_json)
      dictionary_endpoint = stub_dictionary_endpoint.to_timeout
      DGFIP::ADELIE::Authenticate.call(provider_name: 'DGFIP - Adélie')

      expect(dictionary_of(2022).dictionary).to eq(local_dictionary(2022))
      dictionary_of(2021)

      expect(authentication_endpoint).to have_been_requested.once
      expect(dictionary_endpoint).to have_been_requested.once
    end
  end

  describe 'when another server process met the outage' do
    it 'does not call DGFIP' do
      dictionary_endpoint = stub_dictionary_endpoint.to_timeout
      dictionary_of(2022)

      allow(Rails).to receive(:cache).and_return(cache_of_another_process)

      expect(dictionary_of(2021).dictionary).to eq(local_dictionary(2021))
      expect(dictionary_endpoint).to have_been_requested.once
    end
  end

  describe 'when DGFIP answers but has not published the dictionary of a year' do
    [
      { status: 204 },
      { status: 400 },
      { status: 404 },
      { status: 422 },
      { status: 200, body: { dictionnaire: [] }.to_json }
    ].each do |answer|
      it "keeps calling DGFIP for the other years after a #{answer[:status]}" do
        stub_dictionary_endpoint.with(query: hash_including('annee' => unpublished_year.to_s)).to_return(answer)
        stub_dictionary_endpoint.with(query: hash_including('annee' => '2022')).to_return(remote_answer)

        dictionary_of(unpublished_year)

        expect(dictionary_of(2022).dictionary).to include(remote_entry)
      end
    end
  end
end
