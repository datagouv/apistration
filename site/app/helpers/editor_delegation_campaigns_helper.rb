module EditorDelegationCampaignsHelper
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
