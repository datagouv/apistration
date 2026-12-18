RSpec.describe EditorToken do
  it 'has a valid factory' do
    expect(build(:editor_token)).to be_valid
  end

  describe '#rehash' do
    subject { editor_token.rehash }

    let(:editor_token) { create(:editor_token) }

    it 'returns a JWT string' do
      expect(subject).to be_a(String)
    end

    it 'contains editor: true in payload' do
      payload = AccessToken.decode(subject)

      expect(payload[:editor]).to be true
    end

    it 'contains expected fields' do
      payload = AccessToken.decode(subject)

      expect(payload[:uid]).to eq(editor_token.id)
      expect(payload[:jti]).to eq(editor_token.id)
      expect(payload[:sub]).to eq(editor_token.editor.name)
      expect(payload[:version]).to eq('1.0')
      expect(payload[:iat]).to eq(editor_token.iat)
      expect(payload[:exp]).to eq(editor_token.exp)
    end

    it 'contains empty scopes (resolved dynamically via delegation)' do
      payload = AccessToken.decode(editor_token.rehash)

      expect(payload[:scopes]).to eq([])
    end
  end

  describe '#allowed_ips' do
    it 'is optional' do
      expect(build(:editor_token, allowed_ips: [])).to be_valid
    end

    it 'stores exact IPs as /32 entries' do
      editor_token = create(:editor_token, allowed_ips: ['203.0.113.10'])

      expect(editor_token.reload.allowed_ips).to eq([IPAddr.new('203.0.113.10/32')])
    end

    it 'stores an IPv4-mapped IPv6 entry as its IPv4, the only form the API matches' do
      editor_token = create(:editor_token, allowed_ips: ['::ffff:203.0.113.10'])

      expect(editor_token.reload.allowed_ips_as_strings).to eq(['203.0.113.10/32'])
    end

    it 'accepts up to 10 CIDR ranges' do
      editor_token = build(:editor_token, allowed_ips: ['203.0.113.0/24', '198.51.100.42'])

      expect(editor_token).to be_valid
    end

    it 'rejects private ranges' do
      editor_token = build(:editor_token, allowed_ips: ['10.0.0.1'])

      expect(editor_token).not_to be_valid
      expect(editor_token.errors[:allowed_ips]).to be_present
    end

    it 'rejects malformed entries' do
      editor_token = build(:editor_token, allowed_ips: ['wat'])

      expect(editor_token).not_to be_valid
    end

    it 'persists a change limited to the prefix of an entry' do
      editor_token = create(:editor_token, allowed_ips: ['203.0.113.0/24'])

      editor_token.update!(allowed_ips_text: '203.0.113.0/28')

      expect(editor_token.reload.allowed_ips_as_strings).to eq(['203.0.113.0/28'])
    end

    it 'validates a change limited to the prefix of an entry' do
      editor_token = create(:editor_token, allowed_ips: ['203.0.112.0/24'])

      editor_token.allowed_ips_text = '203.0.112.0/20'

      expect(editor_token).not_to be_valid
    end
  end

  describe 'allowed_ips within the editor range' do
    let(:editor) { create(:editor, allowed_ips: ['203.0.113.0/24']) }

    it 'is valid when the token IPs fall within an editor range' do
      editor_token = build(:editor_token, editor:, allowed_ips: ['203.0.113.10', '203.0.113.0/28'])

      expect(editor_token).to be_valid
    end

    it 'is valid when the editor declares no range' do
      editor_token = build(:editor_token, editor: create(:editor), allowed_ips: ['203.0.113.10'])

      expect(editor_token).to be_valid
    end

    it 'stays valid with an empty token whitelist even when the editor is restricted' do
      expect(build(:editor_token, editor:, allowed_ips: [])).to be_valid
    end

    it 'rejects a token IP outside every editor range' do
      editor_token = build(:editor_token, editor:, allowed_ips: ['198.51.100.42'])

      expect(editor_token).not_to be_valid
      expect(editor_token.errors[:allowed_ips]).to be_present
    end

    it 'rejects a token range broader than the editor range' do
      editor_token = build(:editor_token, editor:, allowed_ips: ['203.0.113.0/23'])

      expect(editor_token).not_to be_valid
    end

    it 'is not re-checked on a revoke that leaves the whitelist untouched' do
      editor_token = create(:editor_token, editor:, allowed_ips: ['203.0.113.10'])
      editor.update!(allowed_ips: ['198.51.100.0/24'])

      expect { editor_token.revoke! }.to change(editor_token, :blacklisted?).to(true)
    end

    it 'is not re-checked on a prolong that leaves the whitelist untouched' do
      editor_token = create(:editor_token, editor:, allowed_ips: ['203.0.113.10'])
      editor.update!(allowed_ips: ['198.51.100.0/24'])

      expect { editor_token.prolong! }.not_to raise_error
    end

    it 'is re-checked when the whitelist itself is edited' do
      editor_token = create(:editor_token, editor:, allowed_ips: ['203.0.113.10'])

      editor_token.allowed_ips = ['198.51.100.42']

      expect(editor_token).not_to be_valid
      expect(editor_token.errors[:allowed_ips]).to be_present
    end
  end

  describe '#ip_allowed?' do
    context 'without allowed IPs' do
      let(:editor_token) { build(:editor_token, allowed_ips: []) }

      it 'allows any IP' do
        expect(editor_token.ip_allowed?('8.8.8.8')).to be true
      end
    end

    context 'with allowed IPs' do
      let(:editor_token) { build(:editor_token, allowed_ips: ['51.91.107.0/24', '82.96.145.100']) }

      it 'allows an IP inside a declared range' do
        expect(editor_token.ip_allowed?('51.91.107.163')).to be true
      end

      it 'allows a declared exact IP' do
        expect(editor_token.ip_allowed?('82.96.145.100')).to be true
      end

      it 'denies an IP outside every declared entry' do
        expect(editor_token.ip_allowed?('8.8.8.8')).to be false
      end

      it 'denies an unparsable IP' do
        expect(editor_token.ip_allowed?('not-an-ip')).to be false
      end
    end

    context 'when the editor has a declared IP range' do
      let(:editor) { create(:editor, allowed_ips: ['51.91.107.0/24']) }

      it 'denies an IP outside the editor range when the token has no allowed IPs' do
        editor_token = build(:editor_token, editor:, allowed_ips: [])

        expect(editor_token.ip_allowed?('8.8.8.8')).to be false
      end

      it 'allows an IP inside the editor range when the token has no allowed IPs' do
        editor_token = build(:editor_token, editor:, allowed_ips: [])

        expect(editor_token.ip_allowed?('51.91.107.163')).to be true
      end

      it 'denies an IP inside the editor range but outside the token list' do
        editor_token = build(:editor_token, editor:, allowed_ips: ['51.91.107.0/25'])

        expect(editor_token.ip_allowed?('51.91.107.200')).to be false
      end

      it 'denies every IP when the stored editor range holds only unparsable entries' do
        editor.update_column(:allowed_ips, ['not-an-ip'])
        editor_token = build(:editor_token, editor:, allowed_ips: ['8.8.8.8'])

        expect(editor_token.ip_allowed?('8.8.8.8')).to be false
      end
    end
  end

  describe '#expired?' do
    it 'returns true when exp is in the past' do
      editor_token = build(:editor_token, :expired)

      expect(editor_token).to be_expired
    end

    it 'returns false when exp is in the future' do
      editor_token = build(:editor_token)

      expect(editor_token).not_to be_expired
    end
  end

  describe '#blacklisted?' do
    it 'returns true when blacklisted_at is in the past' do
      editor_token = build(:editor_token, :blacklisted)

      expect(editor_token).to be_blacklisted
    end

    it 'returns false when blacklisted_at is nil' do
      editor_token = build(:editor_token)

      expect(editor_token).not_to be_blacklisted
    end

    it 'returns false when blacklisted_at is in the future' do
      editor_token = build(:editor_token, blacklisted_at: 1.month.from_now)

      expect(editor_token).not_to be_blacklisted
    end
  end

  describe '#active?' do
    it 'returns true when not expired and not blacklisted' do
      editor_token = build(:editor_token)

      expect(editor_token).to be_active
    end

    it 'returns false when expired' do
      editor_token = build(:editor_token, :expired)

      expect(editor_token).not_to be_active
    end

    it 'returns false when blacklisted' do
      editor_token = build(:editor_token, :blacklisted)

      expect(editor_token).not_to be_active
    end
  end

  describe '#revoke!' do
    it 'blacklists the token' do
      editor_token = create(:editor_token)

      expect { editor_token.revoke! }.to change(editor_token, :blacklisted?).to(true)
    end
  end

  describe '#rotate' do
    let(:editor_token) { create(:editor_token, exp: 3.months.from_now.to_i, allowed_ips: ['203.0.113.0/24']) }

    it 'revokes the token and returns a fresh one for the same editor' do
      new_token = editor_token.rotate

      expect(editor_token).to be_blacklisted
      expect(new_token).to be_active
      expect(new_token.editor).to eq(editor_token.editor)
      expect(new_token.exp).to be > editor_token.exp
    end

    it 'copies allowed_ips to the new token' do
      expect(editor_token.rotate.allowed_ips).to eq(editor_token.allowed_ips)
    end

    context 'when the replacement token would be invalid' do
      before do
        editor_token.editor.update_column(:allowed_ips, ['192.168.1.1'])
        editor_token.editor.reload
      end

      it 'keeps the current token alive and returns the unsaved replacement with its errors' do
        replacement = editor_token.rotate

        expect(replacement).not_to be_persisted
        expect(replacement.errors[:allowed_ips]).to be_present
        expect(editor_token.reload).not_to be_blacklisted
      end
    end
  end

  describe '.active' do
    let!(:active_token) { create(:editor_token) }
    let!(:expired_token) { create(:editor_token, :expired) }
    let!(:blacklisted_token) { create(:editor_token, :blacklisted) }

    it 'returns only active tokens' do
      expect(described_class.active).to contain_exactly(active_token)
    end
  end

  describe '#prolong!' do
    it 'sets exp to 18 months from now' do
      editor_token = create(:editor_token, exp: 1.month.from_now.to_i)

      editor_token.prolong!

      expect(editor_token.reload.exp).to be_within(5).of(18.months.from_now.to_i)
    end
  end
end
