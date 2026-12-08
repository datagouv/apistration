require 'swagger_helper'

RSpec.describe 'MI - SIAF : Associations', api: :entreprise, type: %i[request swagger] do
  path '/v3/ministere_interieur/siaf/associations/{siren_or_siret_or_rna}' do
    get SwaggerData.get('siaf.associations.title') do
      tags(*SwaggerData.get('siaf.associations.tags'))

      parameter_siren_or_siret_or_rna

      common_action_attributes

      unauthorized_request do
        let(:siren_or_siret_or_rna) { siaf_association_rna_id }
      end

      forbidden_request do
        let(:siren_or_siret_or_rna) { siaf_association_rna_id }
      end

      too_many_requests(MI::SIAF::Associations) do
        let(:siren_or_siret_or_rna) { siaf_association_rna_id }
      end

      describe 'with valid token and mandatory params', :valid do
        response 200, 'Association trouvée' do
          description SwaggerData.get('siaf.associations.description')

          schema build_rswag_response(
            attributes: SwaggerData.get('siaf.associations.attributes'),
            meta: SwaggerData.get('siaf.associations.meta')
          )

          rate_limit_headers

          let(:siren_or_siret_or_rna) { siaf_association_rna_id }

          before do
            stub_siaf_association
          end

          run_test! do
            attributes = SwaggerData.get('siaf.associations.attributes')

            expect(response_json[:data].keys).to match_array(attributes.keys.map(&:to_sym))
            expect(key_paths(response_json[:data]) - documented_key_paths(attributes)).to be_empty
            expect(response_json[:meta]).to eq(date_derniere_mise_a_jour: '2026-12-05')
          end
        end

        describe 'server errors' do
          let(:siren_or_siret_or_rna) { siaf_association_rna_id }

          unprocessable_content_error_request(:siren_or_siret_or_rna)

          response '404', 'Association non trouvée' do
            let(:siren_or_siret_or_rna) { non_existing_rna_id }

            before do
              stub_siaf_association_not_found
            end

            build_rswag_example(NotFoundError.new('SIAF'))

            schema '$ref' => '#/components/schemas/Error'

            run_test!
          end

          common_provider_errors_request(MI::SIAF::Associations)
          common_network_error_request(MI::SIAF::Associations)
        end
      end
    end
  end
end
