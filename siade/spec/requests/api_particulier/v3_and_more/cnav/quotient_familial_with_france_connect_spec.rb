require 'swagger_helper'

{ 3 => 'attributes', 4 => 'v4_attributes' }.each do |version, attributes_key|
  RSpec.describe "API Particulier: CNAV: Quotient Familial with FranceConnect v#{version}", api: :particulier, type: %i[request swagger] do
    path "/v#{version}/dss/quotient_familial/france_connect" do
      get "[FranceConnect] #{SwaggerData.get('cnav.quotient_familial_v2.title')}" do
        tags(*SwaggerData.get('cnav.quotient_familial_v2.tags'))
        deprecated true if version == 3

        common_action_attributes

        cacheable_request

        let(:recipient) { valid_siret(:recipient) }
        let(:Authorization) { 'Bearer super_valid_token' }

        parameter name: :annee,
          in: :query,
          type: SwaggerData.get('cnav.quotient_familial_v2.parameters.annee.type'),
          description: SwaggerData.get('cnav.quotient_familial_v2.parameters.annee.description'),
          example: SwaggerData.get('cnav.quotient_familial_v2.parameters.annee.example'),
          required: false

        parameter name: :mois,
          in: :query,
          type: SwaggerData.get('cnav.quotient_familial_v2.parameters.mois.type'),
          description: SwaggerData.get('cnav.quotient_familial_v2.parameters.mois.description'),
          example: SwaggerData.get('cnav.quotient_familial_v2.parameters.mois.example'),
          required: false

        forbidden_france_connect_request
        missing_france_connect_bearer_token_request

        let(:scopes) { %i[cnaf_quotient_familial cnaf_allocataires cnaf_enfants cnaf_adresse] }

        describe 'with a FranceConnect token' do
          before do
            mock_valid_france_connect_checktoken(scopes:)
            stub_cnav_authenticate('quotient_familial_v2')
          end

          context 'when the quotient familial is found' do
            before do
              stub_cnav_valid_with_franceconnect_data('quotient_familial_v2', siret: recipient)
            end

            response '200', 'Dossier trouvé' do
              description SwaggerData.get('cnav.quotient_familial_v2.description')

              cacheable_response(extra_description: SwaggerData.get('cnav.quotient_familial_v2.cache_duration'))

              schema build_rswag_response(
                attributes: SwaggerData.get("cnav.quotient_familial_v2.#{attributes_key}")
              )

              run_test!
            end
          end

          describe 'when the user is not found' do
            response '422', "Impossible d'identifier l'allocataire" do
              let(:codeCogInseePaysNaissance) { '99623' }
              # rubocop:disable RSpec/ContextWording
              context 'Allocataire non identifié' do
                before do
                  stub_sngi_404('quotient_familial_v2')
                end

                build_rswag_example(ProviderUnprocessableEntityError.new('CNAF & MSA', :unidentified_person))

                schema '$ref' => '#/components/schemas/Error'

                run_test!
              end

              context 'Période trop ancienne' do
                let(:annee) { Time.zone.today.year - 1 }
                let(:mois) { Time.zone.today.month }

                before do
                  stub_cnav_400('quotient_familial_v2', error_code: 40_029, error: 'La date demandee est trop ancienne')
                end

                build_rswag_example(ProviderUnprocessableEntityError.new('CNAF & MSA', :rejected_period, 'La période demandée est antérieure de plus de 23 mois.'), :rejected_period)

                schema '$ref' => '#/components/schemas/Error'

                run_test!
              end
            end
            # rubocop:enable RSpec/ContextWording
          end

          describe 'when the quotient familial is not found' do
            # rubocop:disable-next RSpec/ContextWording
            response '404', 'Dossier allocataire inexistant. Le document ne peut être édité.' do
              context 'Dossier non trouvé MSA' do
                before do
                  stub_cnav_404('quotient_familial_v2', 'MSA')
                end

                build_rswag_example(NotFoundError.new('MSA', "Le dossier allocataire n'a pas été trouvé auprès de la MSA.", title: 'Dossier allocataire absent MSA', with_identifiant_message: false))

                schema '$ref' => '#/components/schemas/Error'

                run_test!
              end

              context 'Dossier non trouvé CNAF' do
                before do
                  stub_cnav_404('quotient_familial_v2', 'CNAF')
                end

                build_rswag_example(NotFoundError.new('CNAF', "Le dossier allocataire n'a pas été trouvé auprès de la CNAF.", title: 'Dossier allocataire absent CNAF', with_identifiant_message: false))

                schema '$ref' => '#/components/schemas/Error'

                run_test!
              end

              context 'Allocataire non référencé' do
                before do
                  stub_rncps_404('quotient_familial_v2')
                end

                build_rswag_example(CNAV::ValidateResponse::ALLOCATAIRE_NOT_REFERENCED.build(provider_name: 'CNAV'))

                schema '$ref' => '#/components/schemas/Error'

                run_test!
              end
            end
          end

          response '502', 'Erreur du fournisseur' do
            # rubocop:disable-next RSpec/ContextWording
            context 'Calcul du quotient familial impossible par la MSA' do
              before do
                stub_cnav_400('quotient_familial_v2', error_code: 40_000, error: 'RESSOURCE INCONNUE, CALCUL QF IMPOSSIBLE', provider_label: 'MSA')
              end

              build_rswag_example(MSAError.new(:qf_calculation_impossible, provider_error_code: 40_000, provider_error_message: 'RESSOURCE INCONNUE, CALCUL QF IMPOSSIBLE'), :qf_calculation_impossible)

              schema '$ref' => '#/components/schemas/Error'

              run_test! do |response|
                error = JSON.parse(response.body)['errors'].first

                expect(error['code']).to eq('10501')
                expect(error['meta']).to eq(
                  'provider' => 'MSA',
                  'provider_error_code' => 40_000,
                  'provider_error_message' => 'RESSOURCE INCONNUE, CALCUL QF IMPOSSIBLE'
                )
              end
            end

            # rubocop:disable-next RSpec/ContextWording
            context 'Erreur inattendue' do
              before do
                stub_cnav_404('quotient_familial_v2')
              end

              build_rswag_example(ProviderUnknownError.new(CNAV::QuotientFamilialV2.provider_name, 'Une erreur inattendue est survenue lors de la collecte des données'), :unexpected_error)

              schema '$ref' => '#/components/schemas/Error'

              run_test!
            end
          end
        end
      end
    end
  end
end
