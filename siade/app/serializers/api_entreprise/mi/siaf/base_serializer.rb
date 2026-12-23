class APIEntreprise::MI::SIAF::BaseSerializer < APIEntreprise::V3AndMore::BaseSerializer
  private

  def documents_served_to_scopes
    data.documents
      .select { |document| scope?(document[:scope]) }
      .map { |document| document.except(:scope).merge(url: download_url(document)) }
  end

  def download_url(document)
    download_proxy_url(
      controller: download_proxy_controller,
      **organisme_identifier,
      file_id: document[:id],
      mime_type: document[:type_mime],
      scope: document[:scope]
    )
  end

  def download_proxy_controller
    fail NotImplementedError
  end

  def organisme_identifier
    fail NotImplementedError
  end
end
