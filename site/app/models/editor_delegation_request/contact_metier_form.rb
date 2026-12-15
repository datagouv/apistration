class EditorDelegationRequest::ContactMetierForm
  include ActiveModel::Model

  attr_reader :fields, :values

  validate :asked_fields_filled
  validates :contact_metier_email, format: { with: URI::MailTo::EMAIL_REGEXP, allow_blank: true }, if: -> { fields.include?('contact_metier_email') }

  def self.model_name
    ActiveModel::Name.new(self, nil, 'EditorDelegationRequest')
  end

  def self.for(requests, campaign_data:)
    fields = EditorDelegationRequest::CONTACT_METIER_ATTRIBUTES.select { |attribute| requests.any? { |request| request.editor_contact_metier(campaign_data:)[attribute].blank? } }

    new(fields, requests.map { |request| used_signatory_values(request, campaign_data:) }.max_by(&:size).to_h)
  end

  def self.used_signatory_values(request, campaign_data:)
    request.signatory_contact_metier.except(*request.editor_contact_metier(campaign_data:).keys)
  end

  def initialize(fields, values)
    @fields = fields
    @values = values.slice(*fields)
  end

  EditorDelegationRequest::CONTACT_METIER_ATTRIBUTES.each do |attribute|
    define_method(attribute) { values[attribute] }
  end

  def assign(attributes)
    @values = attributes.to_h.slice(*fields).transform_values { |value| value.to_s.strip }
    self
  end

  def persisted?
    false
  end

  private

  def asked_fields_filled
    fields.each { |attribute| errors.add(attribute, :blank) if values[attribute].blank? }
  end
end
