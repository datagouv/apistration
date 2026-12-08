RSpec.describe TokenDecorator do
  before do
    Timecop.freeze('01/01/2023')
  end

  after do
    Timecop.return
  end

  describe '#status' do
    subject { described_class.new(token).status }

    context 'when expired' do
      let(:token) { create(:token, exp: 1.day.ago) }

      it { is_expected.to eq('expired') }
    end

    context 'when blacklisted' do
      let(:token) { create(:token, blacklisted_at: 1.day.ago) }

      it { is_expected.to eq('revoked') }
    end

    context 'when now_token' do
      let(:token) { create(:token) }

      it { is_expected.to eq('new_token') }
    end

    context 'when active' do
      let!(:access_log) { create(:access_log, token:) }
      let(:token) { create(:token) }

      it { is_expected.to eq('active') }
    end
  end

  describe '#card_end_timestamp' do
    it 'shows the expiry date of an expired token whose ban was scheduled later' do
      token = create(:token, exp: 1.day.ago.to_i, blacklisted_at: 1.day.from_now).decorate

      expect(token.card_status).to eq('expired')
      expect(token.card_end_timestamp).to eq(token.exp)
    end

    it 'shows the expiry date of a token expiring before its scheduled ban' do
      token = create(:token, exp: 2.days.from_now.to_i, blacklisted_at: 20.days.from_now).decorate

      expect(token.card_status).to eq('expiring_soon')
      expect(token.card_end_timestamp).to eq(token.exp)
    end

    it 'warns that a token expires soon even when its ban comes later' do
      token = create(:token, exp: 5.days.from_now.to_i, blacklisted_at: 60.days.from_now).decorate

      expect(token.card_status).to eq('expiring_soon')
      expect(token.card_end_timestamp).to eq(token.exp)
    end

    it 'shows the ban date of a token banned before it expires' do
      blacklisted_at = 2.days.from_now.change(usec: 0)
      token = create(:token, exp: 1.year.from_now.to_i, blacklisted_at:).decorate

      expect(token.card_status).to eq('revoked_later')
      expect(token.card_end_timestamp).to eq(blacklisted_at.to_i)
    end

    it 'shows the ban date of a token banned before it expired' do
      blacklisted_at = 2.days.ago.change(usec: 0)
      token = create(:token, exp: 1.day.ago.to_i, blacklisted_at:).decorate

      expect(token.card_status).to eq('revoked')
      expect(token.card_end_timestamp).to eq(blacklisted_at.to_i)
    end

    it 'shows the ban date of a revoked token' do
      blacklisted_at = 2.days.ago.change(usec: 0)
      token = create(:token, exp: 1.year.from_now.to_i, blacklisted_at:).decorate

      expect(token.card_end_timestamp).to eq(blacklisted_at.to_i)
    end
  end
end
