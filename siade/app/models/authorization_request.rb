class AuthorizationRequest < ApplicationRecord
  SIREN_LENGTH = 9

  has_many :tokens,
    class_name: 'Token',
    foreign_key: 'authorization_request_model_id',
    inverse_of: :authorization_request

  has_one :security_settings,
    class_name: 'AuthorizationRequestSecuritySettings',
    dependent: :destroy

  has_many :active_editor_delegations,
    -> { active },
    class_name: 'EditorDelegation',
    inverse_of: :authorization_request

  has_many :delegated_editors,
    through: :active_editor_delegations,
    source: :editor

  scope :not_archived_nor_revoked, -> { where(status: nil).or(where.not(status: %w[archived revoked])) }

  def self.siren_of(siret)
    siret.to_s.first(SIREN_LENGTH)
  end

  def suspended?
    has_attribute?(:suspended_at) && self[:suspended_at].present?
  end

  def editor_ips_for_own_tokens
    return [] if security_settings&.allowed_ips.present?

    delegated_editors.pluck(:allowed_ips).flatten
  end

  def allow_foreign_ips
    return false if security_settings.nil?

    security_settings.allow_foreign_ips if security_settings.has_attribute?(:allow_foreign_ips)
  end

  def accepts_recipient?(recipient)
    siret == recipient || (accepts_same_siren_recipients? && Siret.new(recipient).valid? && self.class.siren_of(siret) == self.class.siren_of(recipient))
  end

  private

  def accepts_same_siren_recipients?
    security_settings&.accept_same_siren_recipients || false
  end
end
