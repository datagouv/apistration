class VersionMigration::Selection
  attr_reader :callers, :excluded

  def self.everyone(callers)
    new(callers, targets: callers.groups.flat_map { |group| group.people_by_target.keys }, excluded: [])
  end

  def initialize(callers, targets:, excluded:)
    @callers = callers
    @targets = targets
    @excluded = excluded
  end

  def reread
    self.class.new(callers.reread, targets: @targets, excluded: @excluded)
  end

  def target?(target)
    @targets.include?(target)
  end

  def kept?(person)
    @excluded.exclude?(person.key)
  end

  def people_of(group)
    group.people_by_target.slice(*@targets).values.flatten.select { |person| person.reachable? && kept?(person) }
  end

  def recipients
    @recipients ||= callers.groups
      .flat_map { |group| people_of(group) }
      .group_by(&:key)
      .values
      .map { |same_person| same_person.reduce(:+) }
      .sort_by { |person| [-person.open_callers.size, person.key] }
  end

  def callers_to_warn
    @callers_to_warn ||= recipients.flat_map(&:open_callers).uniq
  end

  def left_out
    @left_out ||= callers.all.reject(&:blocked?) - callers_to_warn
  end

  def notifications
    @notifications ||= recipients.flat_map { |person| notifications_to(person) }
  end

  def notifications_to(person)
    person.open_callers
      .map { |caller| VersionMigrationNotification.for(caller, editor: editor_reached_through[[person.key, caller]], email: person.email, calls: callers.old_calls(caller)) }
      .sort_by(&:rank)
  end

  def digest
    contents = notifications.map { |notification| notification.slice(:email, :authorization_request_id, :reference, :organization_name, :calls) }

    Digest::SHA256.hexdigest([callers.title, *contents.sort_by { |content| content.values.first(2) }].to_json)
  end

  private

  def editor_reached_through
    @editor_reached_through ||= callers.groups.reverse.each_with_object({}) do |group, editors|
      people_of(group).each do |person|
        person.open_callers.each { |caller| editors[[person.key, caller]] = group.editor }
      end
    end
  end
end
