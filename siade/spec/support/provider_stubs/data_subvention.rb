require_relative '../provider_stubs'

module ProviderStubs::DataSubvention
  def stub_datasubvention_subventions_authenticate
    stub_request(:post, "#{Siade.credentials[:data_subvention_url]}/auth/login")
      .with(
        headers: {
          'accept' => 'application/json',
          'Content-Type' => 'application/json'
        }
      )
      .to_return(
        status: 200,
        body: read_payload_file('data_subvention/subventions/authenticate.json')
      )
  end

  def stub_datasubvention_subventions_404(id: valid_siren, token: 'data_subvention_token')
    stub_request(:get, "#{Siade.credentials[:data_subvention_url]}/association/#{id}/grants")
      .with(
        headers: {
          'x-access-token' => token,
          'Content-Type' => 'application/json'
        }
      )
      .to_return(
        status: 404,
        body: read_payload_file('data_subvention/subventions/404.json')
      )
  end

  def stub_datasubvention_subventions_stale_token(id: valid_siren, token: 'stale_data_subvention_token')
    stub_request(:get, "#{Siade.credentials[:data_subvention_url]}/association/#{id}/grants")
      .with(
        headers: {
          'x-access-token' => token,
          'Content-Type' => 'application/json'
        }
      )
      .to_return(
        status: 401,
        body: '{"message":"User not logged"}'
      )
  end

  def stub_datasubvention_subventions_valid(id: valid_siren, token: 'data_subvention_token', payload: 'valid')
    stub_request(:get, "#{Siade.credentials[:data_subvention_url]}/association/#{id}/grants")
      .with(
        headers: {
          'x-access-token' => token,
          'Content-Type' => 'application/json'
        }
      )
      .to_return(
        status: 200,
        body: read_payload_file("data_subvention/subventions/#{payload}.json")
      )
  end
end
