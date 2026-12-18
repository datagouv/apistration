module EditorDelegationCampaignsHelper
  DELEGATION_CAMPAIGNS_TAB = 'campagnes'.freeze
  IMPORT_REPORT_COUNTS = {
    'created' => %w[créée créées],
    'updated' => ['mise à jour', 'mises à jour'],
    'existing_authorization' => ['habilitation existante', 'habilitations existantes'],
    'closed' => ["fermé ou introuvable à l'INSEE", "fermés ou introuvables à l'INSEE"],
    'discarded' => ['ligne écartée', 'lignes écartées']
  }.freeze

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
    summary = IMPORT_REPORT_COUNTS.map { |key, (singular, plural)| pluralize(import_report_count(report, key), singular, plural:) }.join(', ')
    report['failed'].any? ? "#{summary}, #{report['failed'].size} en échec (#{report['failed'].join(', ')})" : summary
  end

  def import_report_count(report, key)
    value = report.fetch(key, [])
    [*value] == value ? value.size : value
  end

  def editor_delegation_closed_establishment_label(establishment)
    closed_on = establishment['closed_on'] && " le #{l(Date.iso8601(establishment['closed_on']), format: '%d/%m/%Y')}"
    state = establishment['reason'] == 'closed_establishment' ? "fermé#{closed_on}" : t(establishment['reason'], scope: 'editor_delegation_import.reasons').downcase_first
    already = 'déjà dans la campagne, exclu des prêts à soumettre' if establishment['already_in_campaign']
    [establishment['name'], state, already].compact.join(', ')
  end
end
