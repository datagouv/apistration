require_relative '../provider_stubs'

# rubocop:disable-next Metrics/ModuleLength
module ProviderStubs::DGFIP
  def mock_dgfip_authenticate
    stub_request(:post, "#{Siade.credentials[:dgfip_apim_base_url]}/token")
      .to_return(status: 200, body: { access_token: 'bearer_token' }.to_json)
  end

  def mock_valid_dgfip_attestation_fiscale(siren, siren_is = nil, siren_tva = nil)
    mock_dgfip_authenticate

    stub_request(:get, %r{#{Siade.credentials[:dgfip_apim_base_url]}/adelie/v1/attestationFiscale.*siren=#{siren}}).to_return(
      status: 200,
      body: extract_valid_dgfip_attestation_fiscale_pdf(siren_is, siren_tva)
    )
  end

  def mock_invalid_dgfip_attestation_fiscale(status)
    stub_request(:get, %r{^#{Siade.credentials[:dgfip_apim_base_url]}/adelie/v1/attestationFiscale}).and_return(
      status:
    )
  end

  def extract_dgfip_liasses_fiscales_payload(name)
    JSON.parse(
      Rails.root.join(
          "spec/fixtures/payloads/dgfip/liasses_fiscales/#{name}.json"
        ).read
    )
  end

  def mock_valid_dgfip_chiffres_affaires(siret)
    mock_dgfip_authenticate

    stub_request(:get, %r{#{Siade.credentials[:dgfip_apim_base_url]}/adelie/v1/chiffreAffaire.*siret=#{siret}}).to_return(
      status: 200,
      body: read_payload_file('dgfip/chiffre_affaires/valid.json')
    )
  end

  def mock_invalid_dgfip_chiffres_affaires(status)
    mock_dgfip_authenticate

    stub_request(:get, %r{#{Siade.credentials[:dgfip_apim_base_url]}/adelie/v1/chiffreAffaire}).to_return(
      status:
    )
  end

  def mock_valid_dgfip_liasse_fiscale(siren, year, payload_name = 'obligation_fiscale_simplified')
    mock_dgfip_authenticate

    mock_valid_dgfip_dictionnaire(year)

    stub_request(:get, %r{#{Siade.credentials[:dgfip_apim_base_url]}/adelie/v1/getLiasseFiscale\?annee=#{year}.*siren=#{siren}}).to_return(
      status: 200,
      body: read_payload_file("dgfip/liasses_fiscales/#{payload_name}.json")
    )
  end

  def mock_invalid_dgfip_liasse_fiscale(status)
    mock_dgfip_authenticate

    stub_request(:get, %r{#{Siade.credentials[:dgfip_apim_base_url]}/adelie/v1/getLiasseFiscale}).to_return(
      status:
    )
  end

  def mock_valid_dgfip_numero_tva(siren, rows: [{ vat_no: "#{TVAIntracommunautaire.new(siren).cle}#{siren}", issued_date: '2004-01-05' }])
    stub_dgfip_numero_tva_rows(siren, rows)
    mock_dgfip_tva_refresh_date
  end

  def mock_dgfip_tva_refresh_date(last_modified: '2026-06-11T11:00:00+00:00')
    stub_request(:get, "https://www.data.gouv.fr/api/2/datasets/resources/#{DGFIP::TVA::MakeRequest::RESOURCE_ID}/")
      .to_return(status: 200, body: { resource: { last_modified: } }.to_json)
  end

  def mock_invalid_dgfip_numero_tva(status)
    stub_request(:get, %r{#{DGFIP::TVA::MakeRequest::BASE_URL}/api/resources/.+/data/})
      .to_return(status:)
  end

  def mock_dgfip_numero_tva_not_found(siren)
    stub_dgfip_numero_tva_rows(siren, [])
    stub_dgfip_tva_table_size(4_864_386)
  end

  def mock_dgfip_tva_empty_table(siren)
    stub_dgfip_numero_tva_rows(siren, [])
    stub_dgfip_tva_table_size(0)
    Rails.cache.delete(DGFIP::TVA::EnsureTableIsPopulated::POPULATED_CACHE_KEY)
  end

  def stub_dgfip_tva_table_size(total)
    stub_request(:get, %r{#{DGFIP::TVA::MakeRequest::BASE_URL}/api/resources/.+/data/})
      .with { |request| request.uri.query_values.exclude?('vat_no__in') }
      .to_return(status: 200, body: { data: Array.new([total, 1].min) { { vat_no: '72217500016' } }, meta: { total: } }.to_json)
  end

  def stub_dgfip_numero_tva_rows(siren, rows)
    candidates = TVAIntracommunautaire.new(siren).candidates.map { |candidate| candidate.delete_prefix('FR') }

    stub_request(:get, %r{#{DGFIP::TVA::MakeRequest::BASE_URL}/api/resources/.+/data/})
      .with(query: hash_including('vat_no__in' => candidates.join(',')))
      .to_return(status: 200, body: { data: rows, meta: { total: rows.size } }.to_json)
  end

  def mock_valid_dgfip_dictionnaire(year)
    mock_dgfip_authenticate

    stub_request(:get, %r{#{Siade.credentials[:dgfip_apim_base_url]}/adelie/v1/dictionnaire\?annee=#{year}}).to_return(
      status: 200,
      body: read_payload_file('dgfip/dictionary.json')
    )
  end

  private

  def extract_valid_dgfip_attestation_fiscale_pdf(siren_is = nil, siren_tva = nil)
    Rails.root.join(
      'spec/fixtures/pdfs/dgfip_attestations_fiscales',
      extract_valid_dgfip_attestation_fiscale_pdf_name(siren_is, siren_tva)
    ).read
  end

  def build_dgfip_attestation_fiscale_query_params(siren, user_id)
    {
      siren:,
      groupeIS: 'NON',
      groupeTVA: 'NON',
      userId: user_id
    }
  end

  def extract_valid_dgfip_attestation_fiscale_pdf_name(siren_is, siren_tva)
    if siren_is.nil? && siren_tva.nil?
      'basic.pdf'
    elsif siren_is.nil?
      'tva.pdf'
    elsif siren_tva.nil?
      'is.pdf'
    else
      'is_and_tva.pdf'
    end
  end
end
