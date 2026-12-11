require 'swagger_helper'

RSpec.describe 'DGFIP: Numéro de TVA intracommunautaire', api: :entreprise, type: %i[request swagger] do
  path '/v3/dgfip/unites_legales/{siren}/numero_tva' do
    get SwaggerData.get('dgfip.numero_tva.title') do
      tags(*SwaggerData.get('dgfip.numero_tva.tags'))

      cacheable_request

      common_action_attributes

      parameter_siren

      unauthorized_request do
        let(:siren) { valid_siren(:dgfip) }
      end

      too_many_requests(DGFIP::TVA) do
        let(:siren) { valid_siren(:dgfip) }
      end

      describe 'with valid token and mandatory params', :valid do
        response '200', 'Numéro de TVA trouvé' do
          before do
            mock_valid_dgfip_numero_tva(siren)
          end

          let(:siren) { valid_siren(:dgfip) }

          description SwaggerData.get('dgfip.numero_tva.description')

          cacheable_response

          rate_limit_headers

          schema build_rswag_response(
            attributes: SwaggerData.get('dgfip.numero_tva.attributes'),
            meta: SwaggerData.get('dgfip.numero_tva.meta')
          )

          run_test!
        end

        context 'when the provider returns no result' do
          before do
            mock_dgfip_numero_tva_not_found(siren)
          end

          let(:siren) { valid_siren(:dgfip) }

          response '404', 'Non trouvé' do
            schema '$ref' => '#/components/schemas/Error'

            build_rswag_example(NotFoundError.new('DGFIP - TVA'))

            run_test!
          end
        end

        context 'when the DGFIP dataset published on tabular-api is empty' do
          before do
            mock_dgfip_tva_empty_table(siren)
          end

          let(:siren) { valid_siren(:dgfip) }

          response '502', 'Base des numéros de TVA vide' do
            schema '$ref' => '#/components/schemas/Error'

            build_rswag_example(DGFIPTVAError.new(:empty_table))

            run_test!
          end
        end

        describe 'server errors' do
          unprocessable_content_error_request(:siren)

          common_provider_errors_request(DGFIP::TVA)
          common_network_error_request(DGFIP::TVA)
        end
      end
    end
  end
end
