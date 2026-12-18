module EditorDelegationCampaignsHelper
  DELEGATION_CAMPAIGNS_TAB = 'campagnes'.freeze

  def editor_delegation_campaigns_tab(editor)
    EditorProfileTab.new(key: DELEGATION_CAMPAIGNS_TAB, label: 'Campagnes de délégations', partial: 'admin/editors/delegation_campaigns', locals: { editor: }, gaps: 0)
  end

  def editor_delegation_campaigns_tab_selected?
    params[:onglet] == DELEGATION_CAMPAIGNS_TAB
  end

  def editor_delegation_campaign_form_options(editor)
    editor.apis.to_h do |api|
      forms = DatapassReferential.new(api).forms.select { |form| form.scopes.any? }.sort_by(&:uid)

      ["API #{api.capitalize}", forms.map { |form| ["#{form.name || form.uid} (#{form.uid})", form.uid] }]
    end
  end

  def editor_delegation_campaign_prefilled_yaml(campaign)
    campaign.datapass_data.to_yaml.delete_prefix("---\n")
  end

  def editor_delegation_request_delete_button(editor, campaign, row)
    siret = row.request.siret
    emphasis = row.absent_from_last_import ? 'fr-btn--secondary' : 'fr-btn--tertiary-no-outline'

    editor_profile_remove_button(
      admin_editor_delegation_campaign_request_path(editor, campaign, row.request),
      "l'établissement #{siret}",
      "Supprimer l'établissement #{siret} ? Sa demande en brouillon, ses documents et la délégation à l'éditeur disparaissent. Irréversible.",
      action: 'Supprimer',
      classes: "#{emphasis} fr-icon-delete-line fr-btn--icon-left fr-mt-1v"
    )
  end

  def editor_delegation_campaign_api_options(editor)
    editor.apis.map { |api| ["API #{api.capitalize}", api] }
  end

  def editor_delegation_import_report_summary(report)
    summary = "#{report['created']} créées, #{report['updated']} mises à jour, #{report['existing_authorization']} habilitations existantes, #{report['discarded']} lignes écartées"
    report['failed'].any? ? "#{summary}, #{report['failed'].size} en échec (#{report['failed'].join(', ')})" : summary
  end
end
