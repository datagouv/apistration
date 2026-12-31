class VersionMigration::Group
  Person = Data.define(:email, :role, :callers) do
    def key
      email.downcase
    end

    def +(other)
      with(role: [role, other.role].uniq.to_sentence, callers: callers | other.callers)
    end

    def open_callers
      callers.reject(&:blocked?)
    end

    def reachable?
      open_callers.any?
    end

    def blocked_count
      callers.count(&:blocked?)
    end
  end

  attr_reader :editor, :callers

  def initialize(editor, callers)
    @editor = editor
    @callers = callers.sort_by { |caller| -caller.old_total }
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

  def habilitation_target
    "habilitations-#{id}"
  end

  def people_by_target
    { editor_target => editor_contacts, habilitation_target => habilitation_contacts }
  end

  def blocked_count
    callers.count(&:blocked?)
  end

  def old_total
    callers.sum(&:old_total)
  end

  def unreachable_editor?
    editor.present? && editor_contacts.empty?
  end

  def editor_contacts
    @editor_contacts ||= VersionMigration::EditorAddresses.new(editor).uniq { |email, _| email.downcase }.map { |email, role| Person.new(email:, role:, callers:) }
  end

  def habilitation_contacts
    @habilitation_contacts ||= callers
      .group_by { |caller| habilitation_address(caller) }
      .except(nil)
      .group_by { |(email, _), _| email.downcase }
      .except(*editor_contacts.map(&:key))
      .values
      .map { |entries| habilitation_contact(entries) }
  end

  def people
    editor_contacts + habilitation_contacts
  end

  private

  def habilitation_contact(entries)
    email = entries.first.first.first

    Person.new(email:, role: entries.map { |(_, role), _| role }.uniq.to_sentence, callers: entries.flat_map(&:last))
  end

  def habilitation_address(caller)
    contact = caller.authorization_request.contact_technique
    return [contact.email, 'Contact technique'] if contact
    return if caller.reachable_editor?

    demandeur = caller.authorization_request.demandeur
    [demandeur.email, 'Demandeur'] if demandeur
  end
end
