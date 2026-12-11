require 'swagger_helper'

RSpec.describe 'MI - SIAF : Journal des démarches des associations', api: :entreprise, type: %i[request swagger] do
  path '/v3/ministere_interieur/siaf/associations/{rna}/dossiers' do
    get SwaggerData.get('siaf.associations_dossiers.title') do
      tags(*SwaggerData.get('siaf.associations_dossiers.tags'))

      parameter_rna

      common_action_attributes

      unauthorized_request do
        let(:rna) { siaf_association_rna_id }
      end

      forbidden_request do
        let(:rna) { siaf_association_rna_id }
      end

      too_many_requests(MI::SIAF::AssociationsDossiers) do
        let(:rna) { siaf_association_rna_id }
      end

      describe 'with valid token and mandatory params', :valid do
        response 200, 'Dossiers trouvés' do
          description SwaggerData.get('siaf.associations_dossiers.description')

          schema build_rswag_response(
            attributes: SwaggerData.get('siaf.associations_dossiers.attributes')
          )

          rate_limit_headers

          let(:rna) { siaf_association_rna_id }

          before do
            stub_siaf_association_dossiers
          end

          run_test! do
            expect(key_paths(response_json[:data])).to match_array(documented_key_paths(SwaggerData.get('siaf.associations_dossiers.attributes')))
          end
        end

        describe 'server errors' do
          let(:rna) { siaf_association_rna_id }

          unprocessable_content_error_request(:rna)

          response '404', 'Association non trouvée' do
            let(:rna) { non_existing_rna_id }

            before do
              stub_siaf_association_dossiers(rna: non_existing_rna_id, status: 404, body: read_payload_file('mi/siaf/associations_dossiers/not_found.json'))
            end

            build_rswag_example(NotFoundError.new('SIAF'))

            schema '$ref' => '#/components/schemas/Error'

            run_test!
          end

          common_provider_errors_request(MI::SIAF::AssociationsDossiers)
          common_network_error_request(MI::SIAF::AssociationsDossiers)
        end
      end
    end
  end
end
