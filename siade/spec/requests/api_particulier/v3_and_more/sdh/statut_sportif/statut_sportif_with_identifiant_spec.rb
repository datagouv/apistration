require 'swagger_helper'

RSpec.describe 'SDH: Statut Sportif with identifiant SDH', api: :particulier, type: %i[request swagger] do
  path '/v3/sdh/statut_sportif/identifiant' do
    get "[Identifiant] #{SwaggerData.get('sdh.statut_sportif.title')}" do
      tags(*SwaggerData.get('sdh.statut_sportif.tags'))

      common_action_attributes

      parameter name: :identifiant,
        in: :query,
        type: SwaggerData.get('sdh.statut_sportif.parameters.identifiant.type'),
        description: SwaggerData.get('sdh.statut_sportif.parameters.identifiant.description'),
        example: SwaggerData.get('sdh.statut_sportif.parameters.identifiant.example'),
        required: SwaggerData.get('sdh.statut_sportif.parameters.identifiant.required')

      let(:valid_identifiant) { '12345' }
      let(:identifiant) { valid_identifiant }
      let(:recipient) { valid_siret(:recipient) }

      unauthorized_request

      forbidden_request('api_particulier')

      too_many_requests(SDH::StatutSportif)

      let(:scopes) do
        %i[
          sdh_statut_sportif_identite
          sdh_statut_sportif_est_sportif_de_haut_niveau
          sdh_statut_sportif_a_ete_sportif_de_haut_niveau
          sdh_statut_sportif_informations_statut
          sdh_statut_sportif_informations_statuts_precedents
        ]
      end

      describe 'with valid token and mandatory params', :valid do
        %w[former_athlete never_listed].each do |payload|
          describe "when the person has no current statut (#{payload})" do
            before do
              stub_sdh_authenticate
              stub_sdh_statut_sportif_valid('12345', payload:)
            end

            response '200', 'Sportif trouvé' do
              rate_limit_headers

              schema build_rswag_response(
                attributes: SwaggerData.get('sdh.statut_sportif.attributes')
              )

              run_test! do |response|
                informations_statut = JSON.parse(response.body).dig('data', 'informations_statut')

                expect(informations_statut).to eq(
                  'periode' => { 'date_debut_statut' => nil, 'date_fin_statut' => nil },
                  'federation' => { 'code_federation' => nil, 'nom_federation' => nil, 'nom_court_federation' => nil },
                  'etablissement' => { 'code_etablissement' => nil, 'nom_etablissement' => nil },
                  'region' => { 'code_region' => nil, 'nom_region' => nil },
                  'categorie' => { 'code_categorie' => nil, 'nom_categorie' => nil, 'valeur' => nil },
                  'sportif_de_haut_niveau' => nil
                )
              end
            end
          end
        end

        describe 'when found' do
          before do
            stub_sdh_authenticate
            stub_sdh_statut_sportif_valid('12345')
          end

          response '200', 'Sportif trouvé' do
            description SwaggerData.get('sdh.statut_sportif.description')

            rate_limit_headers

            schema build_rswag_response(
              attributes: SwaggerData.get('sdh.statut_sportif.attributes')
            )

            run_test!
          end
        end

        describe 'when not found' do
          before do
            stub_sdh_authenticate
            stub_sdh_statut_sportif_not_found('12345')
          end

          response '404', 'Non trouvé' do
            build_rswag_example(NotFoundError.new('SDH'))

            schema '$ref' => '#/components/schemas/Error'

            run_test!
          end
        end

        describe 'server errors' do
          before do
            stub_sdh_authenticate
            stub_sdh_statut_sportif_valid('12345')
          end

          unprocessable_content_error_request(:identifiant) do
            let(:identifiant) { 'lol' }
          end

          common_provider_errors_request(SDH::StatutSportif)

          common_network_error_request(SDH::StatutSportif)
        end
      end
    end
  end
end
