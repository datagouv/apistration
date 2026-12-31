class VersionMigration::Selection
  attr_reader :audience, :excluded

  def self.everyone(audience)
    new(audience, targets: audience.groups.flat_map { |group| group.people_by_target.keys }, excluded: [])
  end

  def initialize(audience, targets:, excluded:)
    @audience = audience
    @targets = targets
    @excluded = excluded
  end

  def reread
    self.class.new(audience.reread, targets: @targets, excluded: @excluded)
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

  def left_out
    @left_out ||= audience.consumptions.reject(&:blocked?) - consumptions
  end

  def notifications
    @notifications ||= recipients.flat_map { |person| notifications_to(person) }
  end

  def notifications_to(person)
    person.open_consumptions
      .map { |consumption| VersionMigrationNotification.for(consumption, editor: editor_reached_through[[person.key, consumption]], email: person.email, calls: audience.old_calls(consumption)) }
      .sort_by(&:rank)
  end

  def digest
    contents = notifications.map { |notification| notification.slice(:email, :authorization_request_id, :reference, :organization_name, :calls) }

    Digest::SHA256.hexdigest([audience.title, *contents.sort_by { |content| content.values.first(2) }].to_json)
  end

  private

  def editor_reached_through
    @editor_reached_through ||= audience.groups.reverse.each_with_object({}) do |group, editors|
      people_of(group).each do |person|
        person.open_consumptions.each { |consumption| editors[[person.key, consumption]] = group.editor }
      end
    end
  end
end
