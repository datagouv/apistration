class EditorDelegationCampaign::TechnicalContact
  DEFAULTS = {
    'contact_technique_job_title' => 'Contact technique',
    'contact_technique_phone_number' => '0100000000'
  }.freeze
  NAME_PLACEHOLDER = '.'.freeze

  def initialize(editor_contact)
    @editor_contact = editor_contact
  end

  def datapass_data
    return {} if @editor_contact&.email.blank?

    DEFAULTS.merge(
      'contact_technique_given_name' => given_name,
      'contact_technique_family_name' => family_name,
      'contact_technique_email' => @editor_contact.email.downcase,
      'contact_technique_phone_number' => @editor_contact.phone.presence || DEFAULTS['contact_technique_phone_number']
    ).compact_blank
  end

  def fake_phone_number?
    datapass_data.any? && @editor_contact.phone.blank?
  end

  private

  def name_parts
    @name_parts ||= @editor_contact.full_name.to_s.split(' ', 2)
  end

  def given_name
    name_parts.size > 1 ? name_parts.first : NAME_PLACEHOLDER
  end

  def family_name
    name_parts.last || NAME_PLACEHOLDER
  end
end
