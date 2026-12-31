class VersionMigration::Recipients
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

  def initialize(editor, callers)
    @editor = editor
    @callers = callers
  end

  def all
    editor_contacts + habilitation_contacts
  end

  def editor_contacts
    @editor_contacts ||= addresses_of(@editor).uniq { |email, _| email.downcase }.map { |email, role| Person.new(email:, role:, callers: @callers) }
  end

  def habilitation_contacts
    @habilitation_contacts ||= @callers
      .group_by { |caller| habilitation_address(caller) }
      .except(nil)
      .group_by { |(email, _), _| email.downcase }
      .except(*editor_contacts.map(&:key))
      .values
      .map { |entries| habilitation_contact(entries) }
  end

  def reach?(caller)
    habilitation_address(caller).present? || reachable_editor?(caller)
  end

  private

  def habilitation_contact(entries)
    email = entries.first.first.first

    Person.new(email:, role: entries.map { |(_, role), _| role }.uniq.to_sentence, callers: entries.flat_map(&:last))
  end

  def habilitation_address(caller)
    contact = caller.authorization_request.contact_technique
    return [contact.email, 'Contact technique'] if contact
    return if reachable_editor?(caller)

    demandeur = caller.authorization_request.demandeur
    [demandeur.email, 'Demandeur'] if demandeur
  end

  def reachable_editor?(caller)
    caller.editors.any? { |editor| addresses_of(editor).any? }
  end

  def addresses_of(editor)
    return [] unless editor

    contacts_of(editor, 'technical').presence || contacts_of(editor, 'business', 'dpo', 'security').presence || editor.users.map { |user| [user.email, "Membre de l'éditeur"] }
  end

  def contacts_of(editor, *roles)
    editor.contacts
      .select { |contact| roles.include?(contact.role) && contact.email.present? }
      .map { |contact| [contact.email, "Contact de l'éditeur : #{contact.role_label}"] }
  end
end
