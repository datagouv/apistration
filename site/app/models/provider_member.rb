class ProviderMember < ApplicationRecord
  KINDS = %w[business technical other].freeze

  belongs_to :user

  validates :provider_uid, presence: true
  validates :provider_uid, uniqueness: { scope: :user_id }
  validates :kind, inclusion: { in: KINDS }

  attr_writer :dashboard_access

  delegate :email, to: :user, allow_nil: true

  scope :by_kind, -> { includes(:user).in_order_of(:kind, KINDS).order(:created_at) }

  def self.kind_options
    KINDS.map { |kind| [I18n.t("provider_members.kinds.#{kind}"), kind] }
  end

  def self.by_provider_uid(uids)
    members = by_kind.where(provider_uid: uids).group_by(&:provider_uid)

    uids.index_with { |uid| members.fetch(uid, []) }
  end

  def kind_label
    I18n.t("provider_members.kinds.#{kind}")
  end

  def dashboard_access?
    user.present? && user.provider_uids.include?(provider_uid)
  end

  def dashboard_access
    @dashboard_access.nil? ? dashboard_access? : @dashboard_access
  end

  def tracked_attributes
    slice('email', 'provider_uid', 'kind').merge('dashboard_access' => dashboard_access?)
  end
end
