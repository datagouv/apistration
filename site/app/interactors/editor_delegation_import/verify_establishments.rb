class EditorDelegationImport::VerifyEstablishments < ApplicationInteractor
  def call
    sirets.each { |siret| Organization.find_or_create_by!(siret:).refresh_insee_payload! }
  end

  private

  def sirets
    context.rows.map { |row| EditorDelegationImport::SiretCheck.normalize(row['siret']) }
      .uniq
      .select { |siret| EditorDelegationImport::SiretCheck.valid?(siret) }
  end
end
