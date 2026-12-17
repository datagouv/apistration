module EditorDelegationRequestsHelper
  def editor_delegation_request_field_label(field)
    t('editor_delegation_requests.fields').fetch(field.key.to_sym, field.key)
  end

  def editor_delegation_request_field_value(preview, field)
    case field.key
    when 'scopes' then editor_delegation_request_scopes(preview, field.value)
    when 'description' then simple_format(h(editor_delegation_request_text(field.value)), { class: 'fr-text--sm fr-mb-0' }, sanitize: false)
    when EditorDelegationCampaign::CADRE_JURIDIQUE_URL_KEY then external_link_to(field.value, field.value, class: 'break-anywhere')
    else editor_delegation_request_text(field.value)
    end
  end

  private

  def editor_delegation_request_text(value)
    value.to_s == value ? value : value.to_json
  end

  def editor_delegation_request_scopes(preview, scopes)
    tag.ul(class: 'fr-mb-0') do
      safe_join([*scopes].map { |scope| tag.li(safe_join([preview.scope_label(scope), ' ', tag.code(scope, class: 'break-anywhere')])) })
    end
  end
end
