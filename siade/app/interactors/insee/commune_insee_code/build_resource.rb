class INSEE::CommuneINSEECode::BuildResource < BuildResource
  COMMUNE_NOT_FOUND = raises NotFoundError,
    detail: 'Aucun code commune INSEE ne correspond à ces critères'

  before do
    context.errors ||= []
  end

  protected

  def resource_attributes
    {
      code_insee:
    }
  end

  private

  def use_mocked_data?
    context.mocked_data.present?
  end

  def code_insee
    if communes.one?
      communes.first['code']
    elsif communes.many?
      find_commune_with_departement_code!
    else
      resource_not_found!
    end
  end

  def communes
    json_body
  end

  def find_commune_with_departement_code!
    valid_commune = communes.detect { |commune| commune['code'].start_with?(code_cog_insee_departement_naissance) }

    resource_not_found! if valid_commune.blank?

    valid_commune['code']
  end

  def resource_not_found!
    context.errors << build_declared_error(COMMUNE_NOT_FOUND)
    context.fail!
  end

  def code_cog_insee_departement_naissance
    context.params[:code_cog_insee_departement_naissance]
  end
end
