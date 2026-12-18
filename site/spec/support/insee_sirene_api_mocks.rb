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
    seed_insee_token

    stub_request(:get, "https://api.insee.fr/api-sirene/prive/3.11/siret/#{siret}")
      .to_return(status:, body: payload.to_json, headers: { 'Content-Type' => 'application/json' })
  end

  def stub_insee_sirene_open_etablissements
    seed_insee_token

    stub_request(:get, %r{\Ahttps://api\.insee\.fr/api-sirene/prive/3\.11/siret/\d{14}\z}).to_return do |request|
      siret = request.uri.path.split('/').last

      { status: 200, body: insee_sirene_open_payload(siret).to_json, headers: { 'Content-Type' => 'application/json' } }
    end
  end

  def insee_sirene_open_payload(siret)
    fixture = Rails.root.join("spec/fixtures/insee/#{siret}.json")
    return JSON.parse(fixture.read) if fixture.exist?

    { 'etablissement' => { 'siret' => siret, 'uniteLegale' => { 'denominationUniteLegale' => "ETABLISSEMENT #{siret}" }, 'periodesEtablissement' => [{ 'dateFin' => nil, 'etatAdministratifEtablissement' => 'A' }] } }
  end

  def stub_insee_sirene_closed_etablissement(siret, closed_on: '2025-03-31')
    payload = insee_sirene_fixture_payload(siret)
    payload['etablissement']['periodesEtablissement'][0].merge!('etatAdministratifEtablissement' => 'F', 'dateDebut' => closed_on)

    stub_insee_sirene_etablissement(siret, payload:)
  end

  def seed_insee_token
    Rails.cache.write(INSEEAPIAuthentication::TOKEN_CACHE_KEY, 'insee-token', namespace: INSEEAPIAuthentication::CACHE_NAMESPACE)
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
