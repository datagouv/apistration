require 'swagger_helper'

RSpec.describe 'DGEFP: Diplomes et certifications With FranceConnect', api: :particulier, type: %i[request swagger] do
  path '/v3/dgefp/diplomes_certifications/france_connect' do
    get "[FranceConnect] #{SwaggerData.get('dgefp.diplomes_certifications.title')}" do
      tags(*SwaggerData.get('dgefp.diplomes_certifications.tags'))

      common_action_attributes

      let(:recipient) { valid_siret(:recipient) }
      let(:Authorization) { 'Bearer super_valid_token' }

      forbidden_france_connect_request
      missing_france_connect_bearer_token_request

      let(:scopes) { %i[dgefp_diplomes_certifications] }

      describe 'with a FranceConnect token' do
        before do
          mock_valid_france_connect_checktoken(scopes:)
        end

        response '200', 'Diplômes et certifications trouvés', pending: 'Implement endpoint' do
          description SwaggerData.get('dgefp.diplomes_certifications.description')

          rate_limit_headers

          schema build_rswag_response(
            attributes: SwaggerData.get('dgefp.diplomes_certifications.attributes')
          )

          run_test!
        end

        describe 'when no diploma nor certification matches the identity' do
          response '404', 'Non trouvée' do
            build_rswag_example(NotFoundError.new('DGEFP'))

            schema '$ref' => '#/components/schemas/Error'

            run_test!
          end
        end
      end
    end
  end
end
