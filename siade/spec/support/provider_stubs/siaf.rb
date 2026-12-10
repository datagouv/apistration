require_relative '../provider_stubs'

module ProviderStubs::SIAF
  def stub_siaf_fondation(path: valid_rnf_id, status: 200, body: read_payload_file('mi/siaf/fondations/valid.json'))
    stub_request(:get, "#{Siade.credentials[:siaf_url]}/api/v1/fondations/#{path}")
      .with(headers: { 'Token' => Siade.credentials[:siaf_token] })
      .to_return(status:, body:)
  end

  def stub_siaf_fondation_not_found(path: non_existing_rnf_id)
    stub_siaf_fondation(path:, status: 404, body: read_payload_file('mi/siaf/fondations/not_found.json'))
  end

  def stub_siaf_association(path: siaf_association_rna_id, status: 200, body: read_payload_file('mi/siaf/associations/valid.json'))
    stub_request(:get, "#{Siade.credentials[:siaf_url]}/api/v1/associations/#{path}")
      .with(headers: { 'Token' => Siade.credentials[:siaf_token] })
      .to_return(status:, body:)
  end

  def stub_siaf_association_not_found(path: non_existing_rna_id)
    stub_siaf_association(path:, status: 404, body: read_payload_file('mi/siaf/associations/not_found.json'))
  end

  def stub_siaf_association_dossiers(rna: siaf_association_rna_id, status: 200, body: read_payload_file('mi/siaf/associations_dossiers/valid.json'))
    stub_siaf_association(path: "#{rna}/dossiers", status:, body:)
  end
end
