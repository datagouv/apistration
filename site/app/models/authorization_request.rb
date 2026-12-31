class AuthorizationRequest < ApplicationRecord
  MAX_ACTIVE_TOKENS = 5
  CLOSED_STATUSES = %w[archived revoked].freeze

  belongs_to :organization,
    primary_key: :siret,
    foreign_key: :siret,
    inverse_of: :authorization_requests,
    optional: true,
    dependent: nil

  has_many :user_authorization_request_roles, dependent: :destroy do
    def for_user(user)
      where(user:)
    end
  end

  has_many :users, through: :user_authorization_request_roles, source: :user

  has_many :tokens,
    class_name: 'Token',
    foreign_key: 'authorization_request_model_id',
    inverse_of: :authorization_request,
    dependent: :destroy

  has_one :latest_active_token, -> { active.order(created_at: :desc) },
    class_name: 'Token',
    inverse_of: :authorization_request,
    foreign_key: 'authorization_request_model_id',
    dependent: nil

  has_one :security_settings,
    class_name: 'AuthorizationRequestSecuritySettings',
    dependent: :destroy

  has_many :editor_delegations,
    dependent: :destroy
  has_many :editors,
    through: :editor_delegations
  has_one :editor_delegation_request,
    dependent: :restrict_with_exception

  has_many :user_requests, as: :target, dependent: :destroy

  def available_editors_for_delegation
    Editor.for_api(api).where.not(id: editor_delegations.active.select(:editor_id))
  end

  validates :external_id, uniqueness: true, allow_blank: true
  validates :external_id, presence: true, unless: -> { status == 'draft' }

  validates :api, inclusion: { in: %w[entreprise particulier] }

  normalizes :follow_up_note, with: ->(note) { note.strip.presence }

  validates :follow_up_note, presence: true, if: :needs_follow_up?, on: :follow_up

  def self.ransackable_attributes(_)
    %w[
      siret
      external_id
      intitule
    ]
  end

  def self.ransackable_associations(_)
    %w[
      demandeur
    ]
  end

  scope :with_tokens_for, ->(api) { where(api:).joins(:tokens) }
  scope :submitted_at_least_once, -> { where.not(first_submitted_at: nil) }

  scope :not_archived, -> { where.not(status: 'archived') }
  scope :archived, -> { where(status: 'archived') }
  scope :closed, -> { where(status: CLOSED_STATUSES) }
  scope :eligible_for_token_creation, -> { where.not(validated_at: nil).where.not(status: CLOSED_STATUSES).where(suspended_at: nil) }
  scope :for_api, ->(api) { where(api:) }
  scope :matching, ->(term) { AuthorizationRequestSearchQuery.new(all, term).call }
  scope :needing_follow_up, -> { where(needs_follow_up: true) }
  scope :viewable_by_users, -> { where('(status in (?) or validated_at is not null) and status is distinct from ?', %w[archived revoked validated], 'refused') }
  scope :listed_to_users, -> { viewable_by_users.where('status is distinct from ?', 'archived') }

  has_many :contacts_authorization_request_roles,
    -> { where.not(role: 'demandeur') },
    class_name: 'UserAuthorizationRequestRole',
    inverse_of: :authorization_request,
    dependent: :destroy

  has_one :demandeur_authorization_request_role,
    -> { where(role: 'demandeur') },
    class_name: 'UserAuthorizationRequestRole',
    inverse_of: :authorization_request,
    dependent: :destroy

  has_one :contact_technique_authorization_request_role,
    -> { where(role: 'contact_technique') },
    class_name: 'UserAuthorizationRequestRole',
    inverse_of: :authorization_request,
    dependent: :destroy

  has_one :contact_metier_authorization_request_role,
    -> { where(role: 'contact_metier') },
    class_name: 'UserAuthorizationRequestRole',
    inverse_of: :authorization_request,
    dependent: :destroy

  has_many :contacts, through: :contacts_authorization_request_roles, source: :user
  has_one :demandeur, through: :demandeur_authorization_request_role
  has_one :contact_technique, through: :contact_technique_authorization_request_role
  has_one :contact_metier, through: :contact_metier_authorization_request_role

  def contacts_no_demandeur
    contacts.reject { |user| user == demandeur }
  end

  def archived?
    status == 'archived'
  end

  def closed?
    CLOSED_STATUSES.include?(status)
  end

  def archive!
    with_lock do
      update!(status: 'archived')

      revoke_editor_delegations!
    end
  end

  def eligible_for_token_creation?
    validated_at.present? && !closed? && !suspended?
  end

  def suspended?
    suspended_at.present?
  end

  def last_suspension
    AdminActivity.last_change(self, 'authorization_request_suspended')
  end

  def last_follow_up_update
    AdminActivity.last_change(self, 'authorization_request_follow_up_updated')
  end

  def reusable_tokens
    tokens.not_blacklisted.where(exp: Token::EXPIRED_EXTENSION_LIMIT.ago.to_i..).order(created_at: :desc)
  end

  def displayed_status
    suspended? && !closed? ? 'suspended' : status
  end

  def allowed_ip_ranges
    Array(security_settings&.allowed_ips)
  end

  def usable_allowed_ip_ranges
    allowed_ip_ranges.filter_map { |entry| AllowedIpsValidator.parse(entry) }
  end

  def expired_token_to_extend
    return if tokens.active.exists?

    tokens
      .where(blacklisted_at: nil, exp: Token::EXPIRED_EXTENSION_LIMIT.ago.to_i..)
      .order(exp: :desc, created_at: :desc, id: :desc)
      .first
  end

  def active_tokens_limit_reached?
    tokens.active.count >= MAX_ACTIVE_TOKENS
  end

  def revoke!
    with_lock do
      revoked_tokens = tokens.not_blacklisted.to_a.each(&:revoke!)

      update!(status: 'revoked')

      revoke_editor_delegations!
      revoked_tokens
    end
  end

  private

  def revoke_editor_delegations!
    revoked_at = Time.zone.now

    editor_delegations.active.each { |delegation| delegation.update!(revoked_at:) }
  end
end
