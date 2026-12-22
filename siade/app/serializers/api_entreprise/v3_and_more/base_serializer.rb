class APIEntreprise::V3AndMore::BaseSerializer < BaseSerializer
  protected

  def url_for_proxied_file(url)
    url_for(
      controller: 'api_entreprise/proxied_files',
      action: :show,
      uuid: ProxiedFileService.set(url)
    )
  rescue ProxiedFileService::ConnectionError
    url
  end

  def download_proxy_url(controller:, **document_params)
    url_for(
      controller:,
      action: :show,
      uuid: StringEncryptorService.instance.encrypt_url_safe(document_params.merge(download_caller_params).to_json)
    )
  end

  def download_caller_params
    {
      timestamp: Time.zone.now.to_i,
      token_id: current_user.token_id,
      token_type: current_user.editor? ? 'editor' : 'classic',
      authorization_request_id: current_user.authorization_request_id
    }
  end

  def url_for(params = {})
    host = Rails.env.production? ? url_domain : "#{Rails.env}.#{url_domain}"

    Rails.application.routes.url_helpers.url_for(params.merge(host:))
  end

  def url_domain
    'entreprise.api.gouv.fr'
  end
end
