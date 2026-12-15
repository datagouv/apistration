module EditorDelegationRequest::ContactMetier
  extend ActiveSupport::Concern

  def editor_contact_metier(campaign_data:)
    campaign_data.merge(data).slice(*EditorDelegationRequest::CONTACT_METIER_ATTRIBUTES).compact_blank
  end

  def contact_metier(campaign_data:)
    signatory_contact_metier.slice(*EditorDelegationRequest::CONTACT_METIER_ATTRIBUTES).merge(editor_contact_metier(campaign_data:))
  end

  def contact_metier_missing?(campaign_data:)
    contact_metier(campaign_data:).size < EditorDelegationRequest::CONTACT_METIER_ATTRIBUTES.size
  end

  def asks_contact_metier?(campaign_data:)
    signatory_contact_metier.present? || editor_contact_metier(campaign_data:).size < EditorDelegationRequest::CONTACT_METIER_ATTRIBUTES.size
  end

  def signatory_contact_metier=(attributes)
    super(attributes.to_h.slice(*EditorDelegationRequest::CONTACT_METIER_ATTRIBUTES).to_h { |attribute, value| [attribute, normalized_contact_value(attribute, value)] }.compact_blank)
  end

  private

  def normalized_contact_value(attribute, value)
    value = value&.strip
    value = value&.downcase if EditorDelegationRequest::DOWNCASED_ATTRIBUTES.include?(attribute)

    self.class.anonymized_in_staging(attribute, value.presence)
  end
end
