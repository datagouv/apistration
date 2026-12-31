class UserRequest::AllowedIpsChange < UserRequest
  TARGETS = {
    'Editor' => 'UserRequest::AllowedIpsChange::EditorTarget',
    'AuthorizationRequest' => 'UserRequest::AllowedIpsChange::AuthorizationRequestTarget'
  }.freeze

  delegate :lock!, :editors_filtering_instead, to: :change_target, prefix: :target

  validate :entries_given, on: :create
  validate :entries_acceptable, on: :create
  validate :entries_changed, on: :create

  def self.canonical(entry)
    ip = AllowedIpsValidator.parse(AllowedIpsValidator.unmapped(entry))
    return entry unless ip&.ipv4?

    ip.prefix == 32 ? ip.to_s : ip.cidr
  end

  def allowed_ips_text
    @allowed_ips_text || requested_ips.join("\n")
  end

  def allowed_ips_text=(value)
    @allowed_ips_text = value.to_s
    self.after = { 'allowed_ips' => canonical_ips(@allowed_ips_text.split(/[\s,]+/).compact_blank) }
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

  def unchanged_ips
    previous_ips & requested_ips
  end

  def first_list?
    previous_ips.empty? && target_editors_filtering_instead.empty?
  end

  def current_ips
    canonical_ips(change_target.current_ips)
  end

  def acceptance_blocker
    return :requester_not_allowed unless change_target.changeable_by?(requester, api:)

    :stale if stale?
  end

  def capture_before
    self.before = { 'allowed_ips' => current_ips }
  end

  def apply(admin:)
    change_target.update(requested_ips, admin:, namespace: api)
  end

  def stale?
    current_ips.sort != previous_ips.sort
  end

  private

  def change_target
    @change_target ||= TARGETS.fetch(target_type).constantize.new(target)
  end

  def canonical_ips(entries)
    entries.map { |entry| self.class.canonical(entry) }.uniq
  end

  def tolerated_ips
    @tolerated_ips ||= canonical_ips(change_target.tolerated_ips)
  end

  def entries_given
    errors.add(:allowed_ips_text, :blank) if requested_ips.empty?
  end

  def entries_acceptable
    AllowedIpsValidator.new(attributes: [:allowed_ips_text]).validate_each(self, :allowed_ips_text, requested_ips - tolerated_ips)

    return if errors.of_kind?(:allowed_ips_text, :too_many_ips) || requested_ips.size <= max_entries

    errors.add(:allowed_ips_text, :too_many_ips, count: max_entries)
  end

  def max_entries
    [AllowedIpsValidator::MAX_ENTRIES, tolerated_ips.size].max
  end

  def entries_changed
    errors.add(:allowed_ips_text, :unchanged) if requested_ips.any? && requested_ips.sort == previous_ips.sort
  end
end
