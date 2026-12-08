class APIEntreprise::MI::SIAF::AssociationsOpenDataSerializer::V3 < APIEntreprise::MI::SIAF::AssociationsSerializer::V3
  attribute :identite do
    data.identite.except(:courriel, :telephone)
  end
end
