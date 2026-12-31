class VersionMigration::EditorAddresses
  include Enumerable

  def initialize(editor)
    @editor = editor
  end

  def each(&)
    addresses.each(&)
  end

  private

  def addresses
    return [] unless @editor

    contacts('technical').presence || contacts('business', 'dpo', 'security').presence || @editor.users.map { |user| [user.email, "Membre de l'éditeur"] }
  end

  def contacts(*roles)
    @editor.contacts
      .select { |contact| roles.include?(contact.role) && contact.email.present? }
      .map { |contact| [contact.email, "Contact de l'éditeur : #{contact.role_label}"] }
  end
end
