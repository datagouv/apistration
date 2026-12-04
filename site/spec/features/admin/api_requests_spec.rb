require 'rails_helper'

RSpec.describe 'Admin: API requests' do
  let(:admin) { create(:user, :admin) }

  before do
    login_as(admin)
  end

  context 'when using API Entreprise', app: :api_entreprise do
    let(:siade_entreprise_url) { APIEntreprise::BASE_URL }
    let(:default_object_value) { "user_#{admin.id}" }

    def valid_api_entreprise_request?(req, context:, object:)
      query = Rack::Utils.parse_nested_query(req.uri.query)
      query['context'] == context &&
        query['object'] == object &&
        query['recipient'] == '13002526500013'
    end

    describe 'visiting the API requests page' do
      it 'displays the API requests form with endpoint selector' do
        visit admin_api_requests_path

        expect(page).to have_text('Requêtes API')
        expect(page).to have_select('endpoint_uid')
        expect(page).to have_no_select('api')
        expect(page).to have_field('Contexte', with: 'Débugging')
        expect(page).to have_no_field('object')
        expect(page).to have_button('Envoyer la requête', disabled: true)
      end
    end

    describe 'choosing the endpoint by searching for it', :js do
      it 'filters the endpoints on what the admin types, then loads the parameters of the one picked' do
        visit admin_api_requests_path

        find('[role="combobox"]', text: 'Sélectionner un endpoint').click
        find_field(type: 'search').fill_in with: 'donnees unite legale v3'

        expect(page).to have_css('[role="option"]', text: 'Données unité légale (v3)')
        expect(page).to have_no_css('[role="option"]', text: "Chiffre d'affaires (v3)")

        find('[role="option"]', text: 'Données unité légale (v3)').click

        expect(page).to have_field('siren')
        expect(page).to have_css('[role="combobox"]', text: 'Données unité légale (v3)')
      end

      it 'picks the first match with the keyboard alone' do
        visit admin_api_requests_path

        page.execute_script('document.querySelector(\'[role="combobox"]\').focus()')
        page.send_keys(:enter)
        page.send_keys('Données unité légale (v3)', :enter)

        expect(page).to have_field('siren')
        expect(page).to have_css('[role="combobox"]', text: 'Données unité légale (v3)')
      end

      it 'never fires the API call of the endpoint already filled in when Enter is pressed in the search' do
        stub_request(:get, %r{#{siade_entreprise_url}/v3/insee/sirene/unites_legales/130025265})
        visit admin_api_requests_path(endpoint_uid: '/v3/insee/sirene/unites_legales/{siren}')
        fill_in 'siren', with: '130025265'
        page.execute_script(<<~JS)
          window.formSubmitted = false;
          document.querySelector('form').addEventListener('submit', (event) => {
            window.formSubmitted = true;
            event.preventDefault();
          });
        JS

        find('[role="combobox"]').click
        find_field(type: 'search').send_keys('introuvable', :enter)

        expect(page.evaluate_script('window.formSubmitted')).to be(false)
        expect(a_request(:get, %r{#{siade_entreprise_url}/v3/insee/sirene/unites_legales/130025265})).not_to have_been_made
      end

      it 'says so when nothing matches' do
        visit admin_api_requests_path

        find('[role="combobox"]').click
        find_field(type: 'search').fill_in with: 'introuvable'

        expect(page).to have_text('Aucun résultat')
        expect(page).to have_no_css('[role="option"]')
      end
    end

    describe 'making an API Entreprise request' do
      let(:response_body) { { data: { siren: '130025265' } }.to_json }
      let(:custom_context) { 'Admin custom trace' }

      before do
        stub_request(:get, %r{#{siade_entreprise_url}/v3/insee/sirene/unites_legales/130025265})
          .to_return(status: 200, body: response_body)
      end

      it 'substitutes path parameters and calls the correct URL' do
        visit admin_api_requests_path(endpoint_uid: '/v3/insee/sirene/unites_legales/{siren}')

        expect(page).to have_field('siren')
        expect(page).to have_button('Envoyer la requête', disabled: false)
        fill_in 'context', with: custom_context
        fill_in 'siren', with: '130025265'
        click_on 'Envoyer la requête'

        expect(page).to have_text('200')
        expect(page).to have_text('130025265')
        expect(page).to have_no_text('"context"')
        expect(page).to have_no_text('"object"')

        expect(
          a_request(:get, %r{#{siade_entreprise_url}/v3/insee/sirene/unites_legales/130025265})
            .with { |req| valid_api_entreprise_request?(req, context: custom_context, object: default_object_value) }
        ).to have_been_made
      end

      it 'records no raw response reveal when siade sends none' do
        visit admin_api_requests_path(endpoint_uid: '/v3/insee/sirene/unites_legales/{siren}')
        fill_in 'siren', with: '130025265'

        expect { click_on 'Envoyer la requête' }.not_to emit_security_event('admin.provider_response.revealed')
        expect(page).to have_text('130025265')
        expect(a_request(:get, %r{#{siade_entreprise_url}/v3/insee/sirene/unites_legales/130025265})).to have_been_made
      end

      it 'forces object to true_user id even if a forged object is posted' do
        page.driver.submit(
          :post,
          admin_api_requests_path,
          {
            endpoint_uid: '/v3/insee/sirene/unites_legales/{siren}',
            siren: '130025265',
            context: 'Forged context',
            object: 'hacked_object'
          }
        )

        expect(page).to have_text('200')
        expect(page).to have_no_text('"object"')
        expect(page).to have_no_text('hacked_object')

        expect(
          a_request(:get, %r{#{siade_entreprise_url}/v3/insee/sirene/unites_legales/130025265})
            .with { |req| valid_api_entreprise_request?(req, context: 'Forged context', object: default_object_value) }
        ).to have_been_made
      end

      it 'does not forward parameters the endpoint does not declare' do
        page.driver.submit(
          :post,
          admin_api_requests_path,
          {
            endpoint_uid: '/v3/insee/sirene/unites_legales/{siren}',
            siren: '130025265',
            undeclared: 'injected'
          }
        )

        expect(page).to have_text('200')
        expect(
          a_request(:get, %r{#{siade_entreprise_url}/v3/insee/sirene/unites_legales/130025265})
            .with { |req| Rack::Utils.parse_nested_query(req.uri.query).key?('undeclared') }
        ).not_to have_been_made
      end
    end

    describe 'displaying the provider response' do
      let(:provider_body) { { 'message' => 'SIREN inconnu' }.to_json }
      let(:response_body) do
        {
          errors: [{ detail: 'Non trouvé' }],
          meta: {
            provider_response: {
              status: 404,
              headers: { 'content-type' => 'application/json' },
              body: provider_body
            }
          }
        }.to_json
      end

      before do
        stub_request(:get, %r{#{siade_entreprise_url}/v3/insee/sirene/unites_legales/130025265})
          .to_return(status: 404, body: response_body)
      end

      it 'displays the raw provider status, headers and body' do
        visit admin_api_requests_path(endpoint_uid: '/v3/insee/sirene/unites_legales/{siren}')

        fill_in 'siren', with: '130025265'
        click_on 'Envoyer la requête'

        expect(page).to have_text('Réponse du fournisseur de données')
        expect(page).to have_text('404')
        expect(page).to have_text('content-type')
        expect(page).to have_text('SIREN inconnu')
        expect(page).to have_no_text('provider_response')
      end

      it 'records that the admin obtained the raw provider response, without its body nor the requested entity' do
        visit admin_api_requests_path(endpoint_uid: '/v3/insee/sirene/unites_legales/{siren}')
        fill_in 'siren', with: '130025265'

        expect { click_on 'Envoyer la requête' }.to emit_security_event('admin.provider_response.revealed').with(
          actor: { email: admin.email, role: 'admin' },
          target: { type: 'endpoint', id: 'insee_unites_legales_v3' },
          details: {
            endpoint_uid: 'insee/unites_legales_v3',
            endpoint_path: '/v3/insee/sirene/unites_legales/{siren}',
            provider_uids: ['insee'],
            provider_status: 404
          }
        )
      end

      context 'when the provider body is not JSON' do
        let(:provider_body) { '<html><body>Service indisponible</body></html>' }

        it 'displays the raw body' do
          visit admin_api_requests_path(endpoint_uid: '/v3/insee/sirene/unites_legales/{siren}')

          fill_in 'siren', with: '130025265'
          click_on 'Envoyer la requête'

          expect(page).to have_text('<html><body>Service indisponible</body></html>')
        end
      end
    end

    describe 'parameter labels' do
      it 'displays technical field name as label' do
        visit admin_api_requests_path(endpoint_uid: '/v3/insee/sirene/unites_legales/{siren}')

        expect(page).to have_field('siren')
        expect(page).to have_text('siren')
      end
    end
  end

  context 'when using API Particulier', app: :api_particulier do
    let(:siade_particulier_url) { APIParticulier::BASE_URL }

    def valid_api_particulier_request?(req)
      query = Rack::Utils.parse_nested_query(req.uri.query)
      query['prenoms'] == ['Jean'] && query['nomNaissance'] == 'Dupont'
    end

    describe 'making an API Particulier request with array params' do
      let(:response_body) { { data: { quotient_familial: 1500 } }.to_json }

      before do
        stub_request(:get, %r{#{siade_particulier_url}/v3/dss/quotient_familial/identite})
          .to_return(status: 200, body: response_body)
      end

      it 'sends array params properly formatted' do
        visit admin_api_requests_path(endpoint_uid: '/v3/dss/quotient_familial/identite')

        fill_in 'nomNaissance', with: 'Dupont'
        first('input[name="prenoms[]"]').fill_in with: 'Jean'
        fill_in 'anneeDateNaissance', with: '1990'
        fill_in 'moisDateNaissance', with: '01'

        click_on 'Envoyer la requête'

        expect(page).to have_text('200')
        expect(page).to have_text('1500')

        expect(
          a_request(:get, %r{#{siade_particulier_url}/v3/dss/quotient_familial/identite})
            .with { |req| valid_api_particulier_request?(req) }
        ).to have_been_made
      end
    end

    describe 'enum fields' do
      let(:eaje_url) { %r{#{siade_particulier_url}/v3/dss/participation_familiale_eaje/identite} }

      before do
        stub_request(:get, eaje_url).to_return(status: 200, body: { data: {} }.to_json)
      end

      it 'selects the value among the OpenAPI enum' do
        visit admin_api_requests_path(endpoint_uid: '/v3/dss/participation_familiale_eaje/identite')

        expect(page).to have_select('sexeEtatCivil', options: ['', 'M', 'F'])

        select 'F', from: 'sexeEtatCivil'
        click_on 'Envoyer la requête'

        expect(page).to have_select('sexeEtatCivil', selected: 'F')
        expect(a_request(:get, eaje_url).with(query: hash_including('sexeEtatCivil' => 'F'))).to have_been_made
      end
    end

    describe 'making an API Particulier request with headers' do
      let(:eaje_url) { %r{#{siade_particulier_url}/v3/dss/participation_familiale_eaje/identite} }
      let(:response_body) { { data: {}, links: { attestation_pdf: 'https://particulier.api.gouv.fr/attestation.pdf' } }.to_json }

      before do
        stub_request(:get, eaje_url).to_return(status: 200, body: response_body)
      end

      it 'sends the header declared in the OpenAPI definition' do
        visit admin_api_requests_path(endpoint_uid: '/v3/dss/participation_familiale_eaje/identite')

        expect(page).to have_select('X-Generate-Proof', options: ['', 'proof-only', 'pdf'])
        expect(page).to have_no_field('Cache-Control')

        fill_in 'nomNaissance', with: 'Dupont'
        select 'pdf', from: 'X-Generate-Proof'
        click_on 'Envoyer la requête'

        expect(page).to have_text('En-têtes envoyés')
        expect(page).to have_text('attestation.pdf')
        expect(page).to have_select('X-Generate-Proof', selected: 'pdf')

        expect(a_request(:get, eaje_url).with(headers: { 'X-Generate-Proof' => 'pdf' })).to have_been_made
      end
    end

    describe 'array fields' do
      it 'displays add button for array parameters' do
        visit admin_api_requests_path(endpoint_uid: '/v3/dss/quotient_familial/identite')

        expect(page).to have_button('+ Ajouter une valeur')
        expect(page).to have_field('prenoms[]')
      end
    end

    describe 'API Particulier UI' do
      it 'displays technical parameter names' do
        visit admin_api_requests_path(endpoint_uid: '/v3/dss/quotient_familial/identite')

        expect(page).to have_field('nomNaissance')
        expect(page).to have_text('nomNaissance')
      end
    end
  end
end
