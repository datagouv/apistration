class MI::SIAF::BuildResource < BuildResource
  def self.departements
    AppConfig.yaml_file(Rails.root.join('config/data/insee/departements.yml'))
  end

  private

  def service_instructeur
    {
      code: json_body['department'],
      libelle: self.class.departements[json_body['department']]
    }
  end

  def date(iso8601_timestamp)
    return if iso8601_timestamp.blank?

    Date.parse(iso8601_timestamp)
  end
end
