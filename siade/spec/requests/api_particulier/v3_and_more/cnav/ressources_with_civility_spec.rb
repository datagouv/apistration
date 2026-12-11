require 'swagger_helper'

RSpec.describe 'API Particulier CNAV: Ressources with civility', api: :particulier, type: %i[request swagger] do
  path '/v3/dss/ressources/identite' do
    get "[Identité] #{SwaggerData.get('cnav.ressources.title')}" do
      tags(*SwaggerData.get('cnav.ressources.tags'))

      common_action_attributes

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

      let(:nomNaissance) { 'Dupont' }
      let(:'prenoms[]') { %w[jean charlie] }
      let(:anneeDateNaissance) { 1980 }
      let(:moisDateNaissance) { 1 }
      let(:jourDateNaissance) { 1 }
      let(:codeCogInseePaysNaissance) { '99100' }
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

      describe 'with valid token and mandatory params', :valid do
        response '200', 'Ressources trouvées' do
          description SwaggerData.get('cnav.ressources.description')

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

        describe 'when the person has no resources over the period' do
          let(:nomNaissance) { 'Martin' }
          let(:'prenoms[]') { %w[alice] }
          let(:anneeDateNaissance) { 1985 }
          let(:moisDateNaissance) { 6 }
          let(:jourDateNaissance) { 15 }
          let(:sexeEtatCivil) { 'F' }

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

        describe 'when not found' do
          let(:nomNaissance) { 'Lefebvre' }
          let(:'prenoms[]') { %w[claire] }

          response '404', 'Personne non trouvée' do
            build_rswag_example(CNAV::Ressources::MakeRequest::PERSON_NOT_FOUND.build(provider_name: 'Sécurité sociale'))

            schema '$ref' => '#/components/schemas/Error'

            run_test! do |response|
              expect(JSON.parse(response.body).dig('errors', 0, 'title')).to eq('Personne non trouvée')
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
