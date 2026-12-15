RSpec.describe 'Rack::Attack counters', api: :entreprise do
  let(:authorization_request) { AuthorizationRequest.create!(siret: '12345678901234') }
  let(:token_record) do
    Token.create!(
      iat: 1.day.ago.to_i,
      exp: 1.year.from_now.to_i,
      scopes: Scope.all,
      authorization_request_model_id: authorization_request.id
    )
  end
  let(:jwt) { TokenFactory.new(Scope.all).valid(uid: token_record.id) }
  let(:url) do
    url_for(
      controller: 'api_entreprise/v3_and_more/opqibi/certifications_ingenierie',
      api_version: 3,
      action: 'show',
      siren: '123456789',
      only_path: true,
      _recall: {}
    )
  end

  def request_with_token
    get url, headers: { 'Authorization' => "Bearer #{jwt}" }
  end

  it 'keeps a client quota exhausted when the application cache is cleared, as at each deploy' do
    Timecop.freeze(Time.zone.parse('2026-11-05 12:00:05')) do
      2.times { request_with_token }

      Rails.cache.clear
      request_with_token

      expect(response).to have_http_status(:too_many_requests)
      expect(response.headers['RateLimit-Remaining']).to eq('0')
    end
  end
end
