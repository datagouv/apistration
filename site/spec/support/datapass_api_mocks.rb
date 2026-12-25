module DatapassAPIMocks
  def datapass_formulaires_payload
    JSON.parse(Rails.root.join('spec/fixtures/datapass_api/formulaires.json').read)
  end

  def datapass_definitions_payload
    JSON.parse(Rails.root.join('spec/fixtures/datapass_api/definitions.json').read)
  end

  def stub_datapass_formulaires(formulaires = datapass_formulaires_payload)
    demande_ids = (1001..).each
    stub_datapass_credential

    instance_double(DatapassAPIClient, update_demande: {}, submit_demande: {}, attach_documents: {}, get_demande: { 'state' => 'draft' }).tap do |client|
      allow_datapass_referential(client, formulaires)
      allow(client).to receive(:create_demande) { { 'id' => demande_ids.next } }
      allow(DatapassAPIClient).to receive(:new).and_return(client)
    end
  end

  private

  def stub_datapass_credential
    stub_credential(:datapass_api, url: 'https://datapass.example.test/api/v1', client_id: 'datapass_client_id', client_secret: 'datapass_client_secret')
  end

  def allow_datapass_referential(client, formulaires)
    allow(client).to receive(:get_definition) { |definition_id| datapass_definitions_payload.fetch(definition_id) }
    allow(client).to receive(:list_formulaires) { |definition_id| formulaires_of(formulaires, definition_id) }
  end

  def formulaires_of(formulaires, definition_id)
    formulaires.select { |formulaire| formulaire['uid'].start_with?(definition_id.dasherize) && Hash.try_convert(formulaire['data']) }
  end
end
