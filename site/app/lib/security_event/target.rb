module SecurityEvent::Target
  READABLE_FIELDS = {
    'user' => ->(user) { { email: user.email } },
    'editor' => ->(editor) { { name: editor.name, siret: editor.siret.presence } },
    'authorization_request' => ->(authorization_request) { { datapass_id: authorization_request.external_id } },
    'token' => ->(token) { { datapass_id: token.authorization_request.external_id } },
    'editor_token' => ->(editor_token) { SecurityEvent.editor_identifiers(editor_token.editor) },
    'editor_delegation' => lambda { |delegation|
      { datapass_id: delegation.authorization_request.external_id, **SecurityEvent.editor_identifiers(delegation.editor) }
    }
  }.freeze
  NO_READABLE_FIELDS = ->(_record) { {} }

  def self.for(type, record)
    readable_fields = record.nil? ? {} : READABLE_FIELDS.fetch(type, NO_READABLE_FIELDS).call(record)

    { type:, id: record&.id, **readable_fields.compact }
  end
end
