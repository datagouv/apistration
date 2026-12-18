# frozen_string_literal: true

module INSEESireneAPIMocks
  def insee_sirene_api_etablissement_valid_payload(siret:)
    {
      'header' => {
        'statut' => 200,
        'message' => 'OK'
      },
      'etablissement' => {
        'siren' => siret.first(9)
      }
    }
  end

  def stub_insee_sirene_etablissement(siret, status: 200, payload: insee_sirene_fixture_payload(siret))
    Rails.cache.write(INSEEAPIAuthentication::TOKEN_CACHE_KEY, 'insee-token', namespace: INSEEAPIAuthentication::CACHE_NAMESPACE)

    stub_request(:get, "https://api.insee.fr/api-sirene/prive/3.11/siret/#{siret}")
      .to_return(status:, body: payload.to_json, headers: { 'Content-Type' => 'application/json' })
  end

  def stub_insee_sirene_closed_etablissement(siret, closed_on: '2025-03-31')
    payload = insee_sirene_fixture_payload(siret)
    payload['etablissement']['periodesEtablissement'][0].merge!('etatAdministratifEtablissement' => 'F', 'dateDebut' => closed_on)

    stub_insee_sirene_etablissement(siret, payload:)
  end

  def insee_sirene_fixture_payload(siret)
    JSON.parse(Rails.root.join("spec/fixtures/insee/#{siret}.json").read)
  end

  def insee_sirene_api_not_found_payload
    {
      'header' => {
        'statut' => 404,
        'message' => 'Not Found'
      }
    }
  end
end
