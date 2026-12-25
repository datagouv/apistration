class EditorDelegationCampaignCsvFormatter < CsvFormatter
  COLUMNS = %i[siret nom adresse etat_insee contact_email statut absent_du_dernier_import documents dpo_pris_a_la_cnil contact_metier_demande_au_signataire manquant lien_invitation].freeze

  private

  def columns
    COLUMNS.index_with { |column| method(column) }
  end

  def siret(row)
    row.request.siret
  end

  def nom(row)
    row.organization&.display_name
  end

  def adresse(row)
    row.organization&.address
  end

  def etat_insee(row)
    I18n.t(row.insee_state, scope: 'editor_delegation_campaigns.insee_state')
  end

  def contact_email(row)
    row.request.contact_email
  end

  def statut(row)
    I18n.t(row.request.status, scope: 'editor_delegation_campaigns.request_status').downcase
  end

  def absent_du_dernier_import(row)
    row.absent_from_last_import ? 'oui' : 'non'
  end

  def documents(row)
    row.request.cadre_juridique_documents.size
  end

  def dpo_pris_a_la_cnil(row)
    row.request.data_protection_officer_from_cnil ? 'oui' : 'non'
  end

  def contact_metier_demande_au_signataire(row)
    row.contact_metier_asked ? 'oui' : 'non'
  end

  def manquant(row)
    row.missing.map { |requirement| I18n.t(requirement, scope: 'editor_delegation_campaigns.missing') }.join(', ')
  end

  def lien_invitation(row)
    row.request.invitation_url unless row.request.superseded?
  end
end
