class VersionMigration::Group
  Person = Data.define(:email, :role, :consumptions) do
    def key
      email.downcase
    end

    def +(other)
      with(role: [role, other.role].uniq.to_sentence, consumptions: consumptions | other.consumptions)
    end

    def open_consumptions
      consumptions.reject(&:blocked?)
    end

    def reachable?
      open_consumptions.any?
    end

    def blocked_count
      consumptions.count(&:blocked?)
    end
  end

  attr_reader :editor, :consumptions

  def initialize(editor, consumptions)
    @editor = editor
    @consumptions = consumptions.sort_by { |consumption| -consumption.old_total }
  end

  def id
    editor&.id || 'sans-editeur'
  end

  def name
    editor&.name || 'Sans éditeur'
  end

  def editor_target
    "editeur-#{id}"
  end

  def holder_target
    "habilitations-#{id}"
  end

  def people_by_target
    { editor_target => editor_people, holder_target => holder_people }
  end

  def blocked_count
    consumptions.count(&:blocked?)
  end

  def old_total
    consumptions.sum(&:old_total)
  end

  def unreachable_editor?
    editor.present? && editor_people.empty?
  end

  def editor_people
    @editor_people ||= editor_addresses.uniq { |email, _| email.downcase }.map { |email, role| Person.new(email:, role:, consumptions:) }
  end

  def holder_people
    @holder_people ||= consumptions
      .group_by { |consumption| holder_address(consumption) }
      .except(nil)
      .group_by { |(email, _), _| email.downcase }
      .except(*editor_people.map(&:key))
      .values
      .map { |entries| holder_person(entries) }
  end

  def people
    editor_people + holder_people
  end

  private

  def holder_person(entries)
    email = entries.first.first.first

    Person.new(email:, role: entries.map { |(_, role), _| role }.uniq.to_sentence, consumptions: entries.flat_map(&:last))
  end

  def holder_address(consumption)
    contact = consumption.authorization_request.contact_technique
    return [contact.email, 'Contact technique'] if contact
    return if editor_people.any?

    demandeur = consumption.authorization_request.demandeur
    [demandeur.email, 'Demandeur'] if demandeur
  end

  def editor_addresses
    return [] unless editor

    contacts_addresses('technical').presence || contacts_addresses('business', 'dpo', 'security').presence || editor.users.map { |user| [user.email, "Membre de l'éditeur"] }
  end

  def contacts_addresses(*roles)
    editor.contacts
      .select { |contact| roles.include?(contact.role) && contact.email.present? }
      .map { |contact| [contact.email, "Contact de l'éditeur : #{contact.role_label}"] }
  end
end
