class APIParticulier::V3AndMore::CNAV::RessourcesWithCivilityController < APIParticulier::V3AndMore::CNAV::AbstractCivilityController
  nomenclature organizers: { 3 => ::CNAV::Ressources }

  private

  def organizer_class
    CNAV::Ressources
  end

  def serializer_module
    ::APIParticulier::CNAV::RessourcesSerializer
  end
end
