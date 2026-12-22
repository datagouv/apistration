class AbstractProvider
  include ActiveModel::Model
  include AbstractAPIClass

  attr_accessor :uid,
    :name,
    :external_link

  attr_writer :scopes,
    :routes_or_uid_to_match

  def self.find(uid)
    all.find { |provider| provider.uid == uid }
  end

  def self.all
    provider_i18n_backend.map { |entry| new(entry) }
  end

  def self.users_by_uid(uids)
    users = User.where('provider_uids && ARRAY[?]::varchar[]', uids).to_a

    uids.index_with do |uid|
      users.select { |user| user.provider_uids.include?(uid) }
    end
  end

  def self.filter_by_uid(uids)
    all.select do |provider|
      uids.include?(provider.uid)
    end
  end

  def self.uids_with_dashboard
    @uids_with_dashboard = nil if Rails.env.development?
    @uids_with_dashboard ||= module_parent::Endpoint.all
      .select { |endpoint| endpoint.controller.present? }
      .flat_map { |endpoint| endpoint.provider_uids.to_a }
      .to_set
  end

  def scopes
    @scopes || []
  end

  def routes_or_uid_to_match
    @routes_or_uid_to_match || [uid]
  end

  def routes
    open_api_definition_singleton.routes.select do |path|
      path.include?(uid)
    end
  end

  def dashboard?
    self.class.uids_with_dashboard.include?(uid)
  end

  def users
    User.where('provider_uids @> ARRAY[?]::varchar[]', uid)
  end

  def image_path
    "providers/#{api}/#{uid}.png"
  end

  def self.provider_i18n_backend
    I18n.t("#{api}.providers")
  end

  private

  def open_api_definition_singleton
    @open_api_definition_singleton ||= Kernel.const_get(self.class.name.split('::')[0])::OpenAPIDefinition.instance
  end
end
