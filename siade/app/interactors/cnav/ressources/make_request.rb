class CNAV::Ressources::MakeRequest < MockedInteractor
  include CivilityMockingParams

  PERSON_NOT_FOUND = raises ::NotFoundError,
    provider: 'Sécurité sociale',
    title: 'Personne non trouvée',
    detail: 'Les paramètres fournis ne permettent pas de trouver la personne auprès de la Sécurité sociale.'

  def call
    super

    return unless context.status == 404

    context.errors = [build_declared_error(PERSON_NOT_FOUND)]
    context.fail!
  end

  protected

  def request_uri
    fail NotImplementedError
  end

  def request_params
    fail NotImplementedError
  end
end
