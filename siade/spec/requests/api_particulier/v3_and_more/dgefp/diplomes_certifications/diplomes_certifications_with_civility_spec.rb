require 'swagger_helper'

RSpec.describe 'DGEFP: Diplomes et certifications With Civility', api: :particulier, type: %i[request swagger] do
  path '/v3/dgefp/diplomes_certifications/identite' do
    get "[Identité] #{SwaggerData.get('dgefp.diplomes_certifications.title')}" do
      tags(*SwaggerData.get('dgefp.diplomes_certifications.tags'))

      common_action_attributes

      parameters_identite_pivot(
        params: %w[
          nomNaissance
          prenoms
          anneeDateNaissance
          moisDateNaissance
          jourDateNaissance
          sexeEtatCivil
          codeCogInseeCommuneNaissance
        ],
        required: %w[
          nomNaissance
          prenoms
          anneeDateNaissance
          moisDateNaissance
          jourDateNaissance
          sexeEtatCivil
        ],
        api: 'dgefp'
      )

      let(:nomNaissance) { 'DUPONT' }
      let(:'prenoms[]') { %w[MARIE LOUISE] }
      let(:anneeDateNaissance) { 1990 }
      let(:moisDateNaissance) { 3 }
      let(:jourDateNaissance) { 14 }
      let(:sexeEtatCivil) { 'F' }

      unauthorized_request

      forbidden_request('api_particulier')

      too_many_requests(DGEFP::DiplomesCertifications)

      let(:scopes) { %i[dgefp_diplomes_certifications] }

      describe 'with valid token and mandatory params', :valid do
        response '200', 'Diplômes et certifications trouvés' do
          description SwaggerData.get('dgefp.diplomes_certifications.description')

          rate_limit_headers

          schema build_rswag_response(
            attributes: SwaggerData.get('dgefp.diplomes_certifications.attributes')
          )

          run_test!
        end

        describe 'when no diploma nor certification matches the identity' do
          let(:nomNaissance) { 'INCONNU' }
          let(:'prenoms[]') { %w[PERSONNE] }
          let(:anneeDateNaissance) { 1990 }
          let(:moisDateNaissance) { 1 }
          let(:jourDateNaissance) { 1 }
          let(:sexeEtatCivil) { 'M' }

          response '404', 'Non trouvée' do
            build_rswag_example(NotFoundError.new('DGEFP'))

            schema '$ref' => '#/components/schemas/Error'

            run_test!
          end
        end

        describe 'server errors' do
          unprocessable_content_error_request(:sexe_etat_civil) do
            let(:sexeEtatCivil) { 'lol' }
          end

          common_provider_errors_request(DGEFP::DiplomesCertifications)

          common_network_error_request(DGEFP::DiplomesCertifications)
        end
      end
    end
  end
end
