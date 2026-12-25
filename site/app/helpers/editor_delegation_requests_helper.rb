module EditorDelegationRequestsHelper
  DATA_SUBJECTS = {
    'entreprise' => 'des données sur les entreprises',
    'particulier' => 'des données sur les particuliers'
  }.freeze

  DELEGATION_STEPS = ['S’identifier', 'Compléter les contacts', 'Vérifier et soumettre'].freeze

  def delegation_stepper(step)
    dsfr_stepper(current_step: DELEGATION_STEPS.fetch(step), steps: DELEGATION_STEPS)
  end

  def delegation_legal_frame(batch)
    batch.datapass_data.slice('cadre_juridique_nature', 'cadre_juridique_url').compact_blank
  rescue EditorDelegationCampaign::DatapassFormUnavailable
    {}
  end

  def delegation_procedure_name(batch)
    batch.editor_delegation_campaign.datapass_form&.name
  end

  def of_editor(editor)
    name = editor.name.strip

    name.match?(/\A[aeiouyhâàéèêëîïôûù]/i) ? "d’#{name}" : "de #{name}"
  end

  def delegation_api_name(batch)
    "API #{batch.api.capitalize}"
  end

  def delegation_data_subject(batch)
    DATA_SUBJECTS.fetch(batch.api)
  end

  def delegation_establishment_name(batch, siret, fallback = 'Établissement')
    batch.establishment(siret)&.display_name || fallback
  end

  def proconnect_login_path(batch)
    public_send(:"login_proconnect_#{batch.api}_path")
  end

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
