RSpec.describe 'API Particulier CNAV: access to the NIR call mode', api: :particulier do
  let(:data_scopes) { %w[cnaf_quotient_familial cnaf_allocataires cnaf_enfants cnaf_adresse] }
  let(:nir_scope) { 'cnaf_quotient_familial_modalite_appel_nir' }
  let(:token) { Seeds.new.create_token(id: SecureRandom.uuid, scopes: token_scopes) }
  let(:headers) { { 'Authorization' => "Bearer #{TokenFactory.new([]).valid(uid: token.id)}" } }
  let(:query) { { recipient: '13002526500013', nir: '1800675123456', nomNaissance: 'CHAMPION', 'prenoms[]': ['JEAN-PASCAL'] } }

  before do
    stub_cnav_authenticate('quotient_familial_v2')
    stub_cnav_valid_with_nir('quotient_familial_v2', siret: '13002526500013')
  end

  context 'when the token holds the data scopes but not the NIR call mode scope' do
    let(:token_scopes) { data_scopes }

    it 'refuses the NIR call' do
      get('/v3/dss/quotient_familial/nir', params: query, headers:)

      expect(response).to have_http_status(:forbidden)
    end
  end

  context 'when the token holds only the NIR call mode scope' do
    let(:token_scopes) { [nir_scope] }

    it 'refuses the NIR call' do
      get('/v3/dss/quotient_familial/nir', params: query, headers:)

      expect(response).to have_http_status(:forbidden)
    end
  end

  context 'when the token holds the NIR call mode scope of another API' do
    let(:token_scopes) { data_scopes + ['revenu_solidarite_active_modalite_appel_nir'] }

    it 'refuses the NIR call' do
      get('/v3/dss/quotient_familial/nir', params: query, headers:)

      expect(response).to have_http_status(:forbidden)
    end
  end

  context 'when the token holds a data scope and the NIR call mode scope' do
    let(:token_scopes) { ['cnaf_quotient_familial', nir_scope] }

    it 'calls the provider with the NIR' do
      get('/v3/dss/quotient_familial/nir', params: query, headers:)

      expect(response).to have_http_status(:ok)
    end
  end

  context 'when a NIR call is logged' do
    let(:token_scopes) { data_scopes + [nir_scope] }

    it 'never writes the NIR in the request log' do
      logged_events = []
      allow(LogStasher).to receive(:build_logstash_event).and_wrap_original do |original, *args|
        logged_events << args.first.to_json
        original.call(*args)
      end

      get('/v3/dss/quotient_familial/nir', params: query, headers:)

      expect(logged_events).not_to be_empty
      expect(logged_events).to all(satisfy { |event| event.exclude?('1800675123456') })
    end
  end

  context 'when a NIR is sent to the identity route' do
    let(:token_scopes) { data_scopes + [nir_scope] }

    it 'ignores it and calls the provider with the identity only' do
      stub_cnav_valid('quotient_familial_v2', siret: '13002526500013')

      get('/v3/dss/quotient_familial/identite', params: query.merge(sexeEtatCivil: 'M', anneeDateNaissance: 1980, moisDateNaissance: 6, jourDateNaissance: 12, codeCogInseePaysNaissance: '99100', codeCogInseeCommuneNaissance: '17300'), headers:)

      expect(response).to have_http_status(:ok)
      expect(WebMock).not_to have_requested(:get, /numAssure/)
    end
  end

  context 'with an editor token delegated by an authorization request' do
    let(:editor) { Editor.create!(name: 'CCAS editor', allowed_ips: []) }
    let(:authorization_request) { AuthorizationRequest.create!(siret: '13002526500013', scopes: delegated_scopes) }
    let(:editor_token) { EditorToken.create!(editor:, iat: 1.day.ago.to_i, exp: 1.year.from_now.to_i, allowed_ips: []) }
    let(:headers) { { 'Authorization' => "Bearer #{TokenFactory.new([]).editor_valid(uid: editor_token.id)}" } }

    before { EditorDelegation.create!(editor:, authorization_request:) }

    context 'when the delegated request lacks the NIR call mode scope' do
      let(:delegated_scopes) { data_scopes }

      it 'refuses the NIR call' do
        get('/v3/dss/quotient_familial/nir', params: query, headers:)

        expect(response).to have_http_status(:forbidden)
      end
    end

    context 'when the delegated request holds the NIR call mode scope' do
      let(:delegated_scopes) { data_scopes + [nir_scope] }

      it 'calls the provider with the NIR' do
        get('/v3/dss/quotient_familial/nir', params: query, headers:)

        expect(response).to have_http_status(:ok)
      end
    end
  end
end
