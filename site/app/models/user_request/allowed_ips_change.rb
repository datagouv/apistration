class UserRequest::AllowedIpsChange < UserRequest
  TARGETS = {
    'Editor' => 'UserRequest::AllowedIpsChange::EditorTarget',
    'AuthorizationRequest' => 'UserRequest::AllowedIpsChange::AuthorizationRequestTarget'
  }.freeze

  delegate :current_ips, to: :change_target
  delegate :lock!, to: :change_target, prefix: :target

  validates :allowed_ips_text, presence: true, on: :create
  validate :entries_acceptable, on: :create
  validate :entries_changed, on: :create

  def allowed_ips_text
    @allowed_ips_text || requested_ips.join("\n")
  end

  def allowed_ips_text=(value)
    @allowed_ips_text = value.to_s
    self.after = { 'allowed_ips' => @allowed_ips_text.split(/[\s,]+/).compact_blank.map { |entry| AllowedIpsValidator.unmapped(entry) }.uniq }
  end

  def previous_ips
    Array(before['allowed_ips'])
  end

  def requested_ips
    Array(after['allowed_ips'])
  end

  def added_ips
    requested_ips - previous_ips
  end

  def removed_ips
    previous_ips - requested_ips
  end

  def suggested_ips
    self.class.pending.find_by(target:)&.requested_ips || current_ips
  end

  def stale?
    current_ips.sort != previous_ips.sort
  end

  def capture_before
    self.before = { 'allowed_ips' => current_ips }
  end

  def apply(admin:)
    change_target.update(requested_ips, admin:, namespace: api)
  end

  private

  def change_target
    @change_target ||= TARGETS.fetch(target_type).constantize.new(target)
  end

  def entries_acceptable
    checked_ips = requested_ips - change_target.tolerated_ips
    AllowedIpsValidator.new(attributes: [:allowed_ips_text]).validate_each(self, :allowed_ips_text, checked_ips)

    return if errors.of_kind?(:allowed_ips_text, :too_many_ips) || requested_ips.size <= max_entries

    errors.add(:allowed_ips_text, :too_many_ips, count: max_entries)
  end

  def max_entries
    [AllowedIpsValidator::MAX_ENTRIES, change_target.tolerated_ips.size].max
  end

  def entries_changed
    errors.add(:allowed_ips_text, :unchanged) if requested_ips.any? && requested_ips.sort == previous_ips.sort
  end
end
