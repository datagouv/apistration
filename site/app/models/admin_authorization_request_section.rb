AdminAuthorizationRequestSection = Data.define(:key, :label) do
  def self.all
    [
      new(key: 'informations', label: 'Informations'),
      new(key: 'securite', label: 'Sécurité'),
      new(key: 'trafic', label: 'Trafic')
    ]
  end

  def self.find(key)
    all.find { |section| section.key == key } || all.first
  end

  def tab(**locals)
    PermalinkTab.new(key:, label:, partial: "admin/authorization_requests/#{key}", locals:, gaps: 0)
  end
end
