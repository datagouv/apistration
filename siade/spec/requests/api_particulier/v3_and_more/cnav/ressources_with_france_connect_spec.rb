require 'swagger_helper'

RSpec.describe 'API Particulier CNAV: Ressources with FranceConnect', api: :particulier, type: %i[request swagger] do
  path '/v3/dss/ressources/france_connect' do
    get "[FranceConnect] #{SwaggerData.get('cnav.ressources.title')}" do
      tags(*SwaggerData.get('cnav.ressources.tags'))

      common_action_attributes

      let(:recipient) { valid_siret(:recipient) }
      let(:Authorization) { 'Bearer super_valid_token' }

      forbidden_france_connect_request

      let(:scopes) do
        %i[
          cnav_ressources_totaux
          cnav_ressources_revenus_activite
          cnav_ressources_revenus_remplacement
          cnav_ressources_prestations_sociales
        ]
      end

      describe 'with a FranceConnect token' do
        before do
          mock_valid_france_connect_checktoken(scopes:)
          allow(MockDataBackend).to receive(:get_response_for).and_return(nil)
        end

        response '200', 'Ressources trouvées', pending: 'Implement endpoint' do
          description SwaggerData.get('cnav.ressources.description')

          rate_limit_headers

          schema build_rswag_response(
            attributes: SwaggerData.get('cnav.ressources.attributes'),
            meta: SwaggerData.get('cnav.ressources.meta')
          )

          run_test!
        end

        describe 'when the person is not found' do
          response '404', 'Personne non trouvée' do
            build_rswag_example(CNAV::Ressources::MakeRequest::PERSON_NOT_FOUND.build(provider_name: 'Sécurité sociale'))

            schema '$ref' => '#/components/schemas/Error'

            run_test! do |response|
              expect(JSON.parse(response.body).dig('errors', 0, 'title')).to eq('Personne non trouvée')
            end
          end
        end
      end
    end
  end
end
