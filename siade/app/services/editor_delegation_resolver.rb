class EditorDelegationResolver
  UUID_REGEX = /\A[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\z/

  attr_reader :delegation, :ambiguous

  def initialize(user, params)
    @user = user
    @params = params
    @delegation = nil
    @ambiguous = false
  end

  def resolve
    return if recipient.blank?

    @delegation = find_delegation
  end

  def enriched_user
    return @user unless @delegation

    @user.delegated_to(@delegation.authorization_request)
  end

  private

  def recipient
    @params['recipient']
  end

  def find_delegation
    delegation_id = @params['delegation_id']

    if delegation_id.present?
      find_delegation_by_id(delegation_id)
    else
      find_single_delegation(exact_siret_delegations.presence || same_siren_delegations)
    end
  end

  def find_delegation_by_id(delegation_id)
    return nil unless delegation_id.match?(UUID_REGEX)

    delegation = usable_delegations.find_by(id: delegation_id)
    delegation if delegation&.authorization_request&.accepts_recipient?(recipient)
  end

  def find_single_delegation(delegations)
    if delegations.many?
      @ambiguous = true
      nil
    else
      delegations.first
    end
  end

  def exact_siret_delegations
    usable_delegations.where(authorization_requests: { siret: recipient })
  end

  def same_siren_delegations
    return EditorDelegation.none unless Siret.new(recipient).valid?

    usable_delegations
      .joins(authorization_request: :security_settings)
      .where(authorization_request_security_settings: { accept_same_siren_recipients: true })
      .where('authorization_requests.siret LIKE ?', "#{AuthorizationRequest.siren_of(recipient)}%")
  end

  def usable_delegations
    EditorDelegation.active
      .where(editor_id: @user.editor_id)
      .joins(:authorization_request)
      .merge(AuthorizationRequest.not_archived_nor_revoked)
  end
end
