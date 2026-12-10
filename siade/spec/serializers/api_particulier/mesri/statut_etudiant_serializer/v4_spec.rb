RSpec.describe APIParticulier::MESRI::StatutEtudiantSerializer::V4, type: :serializer do
  subject(:admission) { described_class.new(bundled_data, current_user).serializable_hash[:data][:admissions].first }

  let(:bundled_data) { MESRI::StudentStatus::BuildResource.call(response:).bundled_data }

  let(:response) { OpenStruct.new(body: read_payload_file('mesri/student_status/with_ine_valid_response.json')) }

  let(:current_user) { JwtUser.new(uid: SecureRandom.uuid, scopes:, jti: SecureRandom.uuid, iat: 1.year.ago.to_i, exp: 1.year.from_now.to_i) }

  context 'with mesri_admission_formation scope' do
    let(:scopes) { %w[mesri_admissions mesri_admission_formation] }

    it 'exposes the formation of each admission' do
      expect(admission[:formation]).to eq(
        cursus: { code: 'L', libelle: 'Licence' },
        diplome: { code: '2300013', type: 'SISE', libelle: 'SOCIOLOGIE' },
        annee_formation: 2
      )
    end
  end

  context 'without mesri_admission_formation scope' do
    let(:scopes) { %w[mesri_admissions mesri_admission_inscrit mesri_admission_regime_formation] }

    it 'keeps the v3 admission attributes only' do
      expect(admission.keys).to contain_exactly(:date_debut, :date_fin, :est_inscrit, :regime_formation)
    end
  end
end
