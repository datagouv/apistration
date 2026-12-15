class AuthorizationRequestConditionFacade < SimpleDelegator
  def editor_delegation_request?
    editor_delegation_request.present?
  end

  def not_editor_delegation_request?
    !editor_delegation_request?
  end
end
