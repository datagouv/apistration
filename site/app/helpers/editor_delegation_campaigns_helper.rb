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
      forms = DatapassReferential.new(api).forms.select { |form| form.scopes.any? }
      ["API #{api.capitalize}", forms.sort_by(&:uid).map { |form| ["#{form.name || form.uid} (#{form.uid})", form.uid] }]
    end
  end

  def editor_delegation_campaign_api_options(editor)
    editor.apis.map { |api| ["API #{api.capitalize}", api] }
  end
end
