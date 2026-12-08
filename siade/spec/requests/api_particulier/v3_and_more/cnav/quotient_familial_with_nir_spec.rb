require 'swagger_helper'

RSpec.describe 'API Particulier CNAV: Quotient Familial with NIR', api: :particulier, type: %i[request swagger] do
  path '/v3/dss/quotient_familial/nir' do
    get "[NIR] #{SwaggerData.get('cnav.quotient_familial_v2.title')}" do
      tags(*SwaggerData.get('cnav.quotient_familial_v2.tags'))

      common_action_attributes

      cacheable_request

      parameter name: :nir,
        in: :query,
        description: SwaggerData.get('cnav.commons.parameters.nir.description'),
        example: SwaggerData.get('cnav.commons.parameters.nir.example'),
        schema: {
          type: :string,
          pattern: SwaggerData.get('cnav.commons.parameters.nir.pattern')
        },
        required: true

      parameter name: :nomNaissance,
        in: :query,
        description: SwaggerData.get('cnav.commons.parameters.nir_nom_naissance.description'),
        example: 'CHAMPION',
        schema: { type: :string },
        required: true

      parameter name: 'prenoms[]',
        in: :query,
        description: SwaggerData.get('cnav.commons.parameters.nir_prenoms.description'),
        schema: { type: :array, items: { type: :string } },
        style: :form,
        explode: true,
        required: false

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

      let(:nir) { '1800675123456' }
      let(:nomNaissance) { 'CHAMPION' }
      let(:'prenoms[]') { %w[JEAN-PASCAL] }

      unauthorized_request

      forbidden_request('api_particulier')

      too_many_requests(CNAV::QuotientFamilialV2::WithNIR)

      before do
        stub_cnav_authenticate('quotient_familial_v2')
      end

      describe 'with valid token and mandatory params', :valid do
        describe 'when the quotient familial is found' do
          before do
            stub_cnav_valid_with_nir('quotient_familial_v2', siret: '13002526500013')
          end

          response '200', 'Quotient Familial trouvé' do
            description SwaggerData.get('cnav.quotient_familial_v2.description')

            cacheable_response(extra_description: SwaggerData.get('cnav.quotient_familial_v2.cache_duration'))

            schema build_rswag_response(
              attributes: SwaggerData.get('cnav.quotient_familial_v2.attributes')
            )

            run_test!
          end
        end

        describe 'when the user is not found' do
          before do
            stub_sngi_404('quotient_familial_v2')
          end

          response '422', "Impossible d'identifier l'allocataire" do
            build_rswag_example(ProviderUnprocessableEntityError.new('CNAF & MSA', :unidentified_person))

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
