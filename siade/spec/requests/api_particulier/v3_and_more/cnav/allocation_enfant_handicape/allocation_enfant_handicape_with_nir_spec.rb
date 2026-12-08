require 'swagger_helper'

RSpec.describe 'API Particulier CNAV: Allocation enfant handicapé (AEEH) with NIR', api: :particulier, type: %i[request swagger] do
  path '/v3/dss/allocation_enfant_handicape/nir' do
    get "[NIR] #{SwaggerData.get('cnav.aeeh.title')}" do
      tags(*SwaggerData.get('cnav.aeeh.tags'))

      common_action_attributes

      cacheable_request

      parameters_nir

      let(:nir) { '1800675123456' }
      let(:nomNaissance) { 'CHAMPION' }
      let(:'prenoms[]') { %w[JEAN-PASCAL] }

      unauthorized_request

      forbidden_request('api_particulier')

      too_many_requests(CNAV::AllocationEnfantHandicape::WithNIR)

      before do
        stub_cnav_authenticate('allocation_enfant_handicape')
      end

      describe 'with valid token and mandatory params', :valid do
        describe 'when the person is found' do
          before do
            stub_cnav_valid_with_nir('allocation_enfant_handicape', siret: '13002526500013')
          end

          response '200', 'Allocation Enfant Handicapé active trouvée' do
            description SwaggerData.get('cnav.aeeh.description')

            cacheable_response(extra_description: SwaggerData.get('cnav.commons.cache_duration'))

            schema build_rswag_response(
              attributes: SwaggerData.get('cnav.aeeh.attributes')
            )

            run_test!
          end
        end

        describe 'when the user is not found' do
          before do
            stub_sngi_404('allocation_enfant_handicape')
          end

          response '422', "Impossible d'identifier l'allocataire" do
            build_rswag_example(ProviderUnprocessableEntityError.new('Sécurité sociale', :unidentified_person))

            schema '$ref' => '#/components/schemas/Error'

            run_test!
          end
        end
      end

      describe 'with an invalid NIR', :valid do
        let(:nir) { '180067512345' }

        response '422', 'NIR invalide' do
          build_rswag_example(UnprocessableEntityError.new(:nir), :nir)

          schema '$ref' => '#/components/schemas/Error'

          run_test!
        end
      end
    end
  end
end
