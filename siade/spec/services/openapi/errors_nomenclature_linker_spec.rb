require 'rails_helper'

RSpec.describe Openapi::ErrorsNomenclatureLinker do
  subject(:link) { described_class.new(open_api, api: :entreprise).perform }

  let(:path) { '/v3/insee/sirene/etablissements/diffusibles/{siret}' }
  let(:operation_id) { 'api_entreprise_v3_insee_etablissements_diffusables' }
  let(:open_api) do
    {
      'paths' => {
        path => {
          'get' => {
            'responses' => {
              '200' => { 'description' => 'Success', 'x-operationId' => operation_id },
              '404' => { 'description' => 'Établissement non trouvé' }
            }
          }
        }
      }
    }
  end

  def not_found
    open_api.dig('paths', path, 'get', 'responses', '404')
  end

  it 'keeps the error label as the response summary, so Redoc renders the links outside the response button' do
    link

    expect(not_found['x-summary']).to eq('Établissement non trouvé')
  end

  it 'links each error response to the operation errors, each link named by its destination' do
    link

    expect(not_found['description']).to include(
      "[nomenclature des erreurs](https://entreprise.api.gouv.fr/v3/errors?operation_id=#{operation_id})",
      '[section « Erreurs » de la fiche](https://entreprise.api.gouv.fr/catalogue/insee/etablissements_diffusibles_v3#erreurs)'
    )
    expect(not_found['description']).not_to include('Établissement non trouvé')
  end

  it 'leaves the 200 response untouched' do
    link

    expect(open_api.dig('paths', path, 'get', 'responses', '200')).to eq('description' => 'Success', 'x-operationId' => operation_id)
  end

  it 'links an already linked response only once' do
    link
    linked = not_found.deep_dup
    described_class.new(open_api, api: :entreprise).perform

    expect(not_found).to eq(linked)
  end
end
