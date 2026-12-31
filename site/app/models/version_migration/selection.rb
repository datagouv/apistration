class VersionMigration::Selection
  attr_reader :audience

  def initialize(audience, targets:, excluded:)
    @audience = audience
    @targets = targets
    @excluded = excluded
  end

  def reread
    self.class.new(audience.reread, targets: @targets, excluded: @excluded)
  end

  def people_of(group)
    group.people_by_target.slice(*@targets).values.flatten.select { |person| person.reachable? && @excluded.exclude?(person.key) }
  end

  def recipients
    @recipients ||= audience.groups
      .flat_map { |group| people_of(group) }
      .group_by(&:key)
      .values
      .map { |same_person| same_person.reduce(:+) }
      .sort_by { |person| [-person.open_consumptions.size, person.key] }
  end

  def consumptions
    @consumptions ||= recipients.flat_map(&:open_consumptions).uniq
  end

  def left_out_count
    audience.consumptions.count { |consumption| !consumption.blocked? } - consumptions.size
  end

  def notifications
    @notifications ||= recipients.flat_map { |person| notifications_to(person) }
  end

  def notifications_to(person)
    person.open_consumptions.map do |consumption|
      VersionMigrationNotification.new(authorization_request: consumption.authorization_request, editor: consumption.editor, email: person.email, calls: audience.old_calls(consumption))
    end
  end

  def digest
    Digest::SHA256.hexdigest(notifications.map { |notification| [notification.email, notification.authorization_request_id, notification.organization_name, notification.calls] }.sort_by { |values| values.first(2) }.to_json)
  end
end
