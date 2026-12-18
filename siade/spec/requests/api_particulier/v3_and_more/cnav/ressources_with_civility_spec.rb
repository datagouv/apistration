require 'swagger_helper'

RSpec.describe 'API Particulier CNAV: Ressources with civility', api: :particulier, type: %i[request swagger] do
  path '/v3/dss/ressources/identite' do
    get "[Identité] #{SwaggerData.get('cnav.ressources.title')}" do
      tags(*SwaggerData.get('cnav.ressources.tags'))

      common_action_attributes

      cacheable_request

      parameters_identite_pivot(
        params: %w[
          nomNaissance
          nomUsage
          prenoms
          anneeDateNaissance
          moisDateNaissance
          jourDateNaissance
          sexeEtatCivil
          codeCogInseePaysNaissance
          codeCogInseeCommuneNaissance
        ],
        required: %w[
          nomNaissance
          prenoms
          anneeDateNaissance
          moisDateNaissance
          jourDateNaissance
          sexeEtatCivil
          codeCogInseePaysNaissance
        ],
        api: 'cnav'
      )

      let(:nomNaissance) { 'CHAMPION' }
      let(:'prenoms[]') { %w[JEAN-PASCAL] }
      let(:anneeDateNaissance) { 1980 }
      let(:moisDateNaissance) { 6 }
      let(:jourDateNaissance) { 12 }
      let(:codeCogInseePaysNaissance) { '99100' }
      let(:codeCogInseeCommuneNaissance) { '17300' }
      let(:sexeEtatCivil) { 'M' }

      unauthorized_request

      forbidden_request('api_particulier')

      too_many_requests(CNAV::Ressources)

      let(:scopes) do
        %i[
          cnav_ressources_totaux
          cnav_ressources_revenus_activite
          cnav_ressources_revenus_remplacement
          cnav_ressources_prestations_sociales
        ]
      end

      before do
        stub_cnav_authenticate('ressources')
      end

      describe 'with valid token and mandatory params', :valid do
        context 'when found' do
          before { stub_cnav_ressources(siret: '13002526500013') }

          response '200', 'Ressources trouvées' do
            description SwaggerData.get('cnav.ressources.description')

            cacheable_response(extra_description: SwaggerData.get('cnav.commons.cache_duration'))

            rate_limit_headers

            schema build_rswag_response(
              attributes: SwaggerData.get('cnav.ressources.attributes'),
              meta: SwaggerData.get('cnav.ressources.meta')
            )

            run_test! do |response|
              body = JSON.parse(response.body)

              expect(body.dig('data', 'revenus_activite', 0, 'payeur', 'siret')).to eq('39929935300011')
              expect(body.dig('meta', 'periode')).to eq('date_debut' => '2025-01-01', 'date_fin' => '2025-03-31')
            end
          end
        end

        context 'when the person has no resources over the period' do
          before { stub_cnav_ressources(fixture: 'make_request_without_ressources', siret: '13002526500013') }

          response '200', 'Personne sans ressources sur la période' do
            run_test! do |response|
              expect(JSON.parse(response.body)['data']).to eq(
                'totaux_mensuels' => [],
                'revenus_activite' => [],
                'revenus_remplacement' => [],
                'prestations_sociales' => []
              )
            end
          end
        end

        context 'with mocked data (staging)' do
          before { allow(Rails.env).to receive(:staging?).and_return(true) }

          let(:nomNaissance) { 'Dupont' }
          let(:'prenoms[]') { %w[jean charlie] }
          let(:moisDateNaissance) { 1 }
          let(:jourDateNaissance) { 1 }
          let(:codeCogInseeCommuneNaissance) { nil }

          response '200', 'Ressources trouvées' do
            run_test! do |response|
              expect(JSON.parse(response.body).dig('data', 'revenus_activite', 0, 'payeur', 'nom')).to eq('Entreprise Exemple')
            end
          end
        end

        context 'when API Sécu cannot identify the person' do
          before { stub_cnav_ressources_error(status: 404, body: read_payload_file('cnav/404-identity-not-found.json')) }

          response '422', 'Personne non identifiée' do
            build_rswag_example(ProviderUnprocessableEntityError.new('Sécurité sociale', :unidentified_person))

            schema '$ref' => '#/components/schemas/Error'

            run_test! do |response|
              expect(JSON.parse(response.body).dig('errors', 0, 'code')).to eq('36560')
            end
          end
        end

        describe 'server errors' do
          unprocessable_content_error_request(:sexe_etat_civil) do
            let(:sexeEtatCivil) { 'lol' }
          end

          common_provider_errors_request(CNAV::Ressources)

          common_network_error_request(CNAV::Ressources)
        end
      end
    end
  end
end
