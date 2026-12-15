require 'swagger_helper'

RSpec.describe 'GIPMDS: Servicecivique With Civility', api: :particulier, type: %i[request swagger] do
  path '/v3/gip_mds/service_civique/identite' do
    get "[Identité] #{SwaggerData.get('gip_mds.service_civique.title')}" do
      tags(*SwaggerData.get('gip_mds.service_civique.tags'))

      common_action_attributes

      parameters_identite_pivot(
        params: %w[
          nomNaissance
          prenoms
          anneeDateNaissance
          moisDateNaissance
          jourDateNaissance
        ],
        required: %w[
          nomNaissance
          prenoms
          anneeDateNaissance
          moisDateNaissance
          jourDateNaissance
        ]
      )

      let(:nomNaissance) { 'DUPONT' }
      let(:'prenoms[]') { %w[MARIE LOUISE] }
      let(:anneeDateNaissance) { 1998 }
      let(:moisDateNaissance) { 3 }
      let(:jourDateNaissance) { 15 }

      unauthorized_request

      forbidden_request('api_particulier')

      too_many_requests(GIPMDS::ServiceCivique)

      let(:scopes) { %i[gip_mds_service_civique_organisme_accueil gip_mds_service_civique_dates] }

      describe 'with valid token and mandatory params', :valid do
        describe 'when found' do
          response '200', 'Identité trouvée' do
            description SwaggerData.get('gip_mds.service_civique.description')

            rate_limit_headers

            schema build_rswag_response(
              attributes: SwaggerData.get('gip_mds.service_civique.attributes')
            )

            run_test!
          end
        end

        describe 'when not found' do
          let(:nomNaissance) { 'INCONNU' }
          let(:'prenoms[]') { %w[PERSONNE] }
          let(:anneeDateNaissance) { 1990 }
          let(:moisDateNaissance) { 1 }
          let(:jourDateNaissance) { 1 }

          response '404', 'Non trouvée' do
            build_rswag_example(NotFoundError.new('GIP-MDS'))

            schema '$ref' => '#/components/schemas/Error'

            run_test!
          end
        end

        describe 'server errors' do
          common_provider_errors_request(GIPMDS::ServiceCivique)

          common_network_error_request(GIPMDS::ServiceCivique)
        end
      end
    end
  end
end
