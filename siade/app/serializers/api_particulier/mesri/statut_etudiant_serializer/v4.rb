class APIParticulier::MESRI::StatutEtudiantSerializer::V4 < APIParticulier::MESRI::StatutEtudiantSerializer::V3
  private

  def admission(initial_inscription)
    final_inscription = super
    final_inscription[:formation] = initial_inscription[:formation] if scope?(:mesri_admission_formation)

    final_inscription
  end
end
