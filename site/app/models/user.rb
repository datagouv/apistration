class User < ApplicationRecord
  self.ignored_columns += %w[phone_number]

  normalizes :email, with: ->(email) { Rails.env.staging? ? PersonalDataAnonymizer.email(email) : email }
  normalizes :first_name, with: ->(first_name) { Rails.env.staging? ? PersonalDataAnonymizer.first_name(first_name) : first_name }
  normalizes :last_name, with: ->(last_name) { Rails.env.staging? ? PersonalDataAnonymizer.last_name(last_name) : last_name }

  has_many :user_authorization_request_roles, dependent: :destroy
  has_many :authorization_requests, -> { distinct.reorder(:created_at) }, through: :user_authorization_request_roles

  has_many :tokens, through: :authorization_requests

  has_many :changelog_subscriptions, dependent: :destroy

  has_many :user_request_subscriptions, dependent: :destroy

  has_many :provider_members, dependent: :destroy

  belongs_to :editor,
    optional: true

  validates :email,
    presence: true,
    uniqueness: { case_sensitive: false },
    format: { with: /#{EMAIL_FORMAT_REGEX}/ }

  before_save :sanitize_email

  scope :added_since_yesterday, -> { where('created_at > ?', 1.day.ago) }

  def self.find_or_initialize_by_email(email)
    insensitive_find_by_email(email) || new(email:)
  end

  def self.insensitive_find_by_email(email)
    return if email.blank?

    find_by(email: email.downcase.strip)
  end

  def self.ransackable_attributes(_)
    %w[
      email
    ]
  end

  def self.ransackable_associations(_)
    %w[
      authorization_requests
    ]
  end

  def confirmed?
    oauth_api_gouv_id.present?
  end

  def subscribed_to_changelog?(scope)
    changelog_subscriptions.active.exists?(scope: scope.to_s)
  end

  def full_name
    "#{last_name.try(:upcase)} #{first_name}"
  end

  def tokens_newly_transfered?
    tokens_newly_transfered
  end

  def roles_for(token)
    UserAuthorizationRequestRole.where(user: self, authorization_request: token.authorization_request).pluck(:role)
  end

  def sanitize_email
    return if email.blank?

    self.email = email.downcase.strip
  end

  def editor?
    editor.present?
  end

  def provider?
    %w[entreprise particulier].any? { |namespace| providers_with_dashboard(namespace).any? }
  end

  def providers_with_dashboard(namespace)
    providers(namespace).select(&:dashboard?)
  end

  def providers(namespace)
    Kernel.const_get("API#{namespace.classify}::Provider").filter_by_uid(provider_uids)
  end

  def admin?
    if Rails.env.production?
      AdminApientreprise.credentials[:admin_emails].include?(email)
    elsif Rails.env.development? || Rails.env.staging?
      %w[
        api-entreprise@yopmail.com
        api-particulier@yopmail.com
      ].include?(email) || email_from_ywh?(email)
    else
      email_from_beta?(email)
    end
  end

  def email_from_ywh?(email)
    /-ywhadmin@yopmail.com$/.match?(email)
  end

  def email_from_beta?(email)
    /@beta.gouv.fr$/.match?(email)
  end
end
