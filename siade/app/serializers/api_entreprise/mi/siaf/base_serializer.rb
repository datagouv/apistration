class APIEntreprise::MI::SIAF::BaseSerializer < APIEntreprise::V3AndMore::BaseSerializer
  private

  def documents_served_to_scopes
    data.documents
      .select { |document| scope?(document[:scope]) }
      .map { |document| document.except(:scope).merge(url: download_url(document)) }
  end

  def download_url(document)
    url_for(
      controller: download_proxy_controller,
      action: :show,
      uuid: StringEncryptorService.instance.encrypt_url_safe(download_link_payload(document).to_json)
    )
  end

  def download_link_payload(document)
    {
      **organisme_identifier,
      file_id: document[:id],
      mime_type: document[:type_mime],
      scope: document[:scope],
      timestamp: Time.zone.now.to_i,
      token_id: current_user.token_id,
      token_type: current_user.editor? ? 'editor' : 'classic',
      authorization_request_id: current_user.authorization_request_id
    }
  end

  def download_proxy_controller
    fail NotImplementedError
  end

  def organisme_identifier
    fail NotImplementedError
  end
end
