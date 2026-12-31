RSpec.describe SiadeAccess do
  subject(:access) { described_class.new(habilitation.reload, tokens: habilitation.tokens.active, delegated_editors: habilitation.editor_delegations.active.map(&:editor)) }

  let(:habilitation) { create(:authorization_request, :validated) }
  let(:token) { habilitation.tokens.first }

  def delegate_to(editor)
    create(:editor_delegation, authorization_request: habilitation, editor:)
  end

  def allow_ips(*allowed_ips, **)
    create(:authorization_request_security_settings, authorization_request: habilitation, allowed_ips:, **)
  end

  def open?
    described_class.open_habilitations.exists?(habilitation.id)
  end

  describe 'who can call' do
    it 'accepts a valid token whatever the status of its habilitation, archived included' do
      %w[validated archived revoked].each do |status|
        habilitation.update!(status:)

        expect(described_class.new(habilitation, tokens: [token], delegated_editors: []).callers.map(&:token)).to eq([token])
        expect(open?).to be(true)
      end
    end

    it 'refuses an expired or banned token' do
      token.update!(exp: 1.minute.ago.to_i)
      expect(open?).to be(false)

      token.update!(exp: 1.year.from_now.to_i, blacklisted_at: 1.minute.ago)
      expect(open?).to be(false)
    end

    it 'refuses every caller of a suspended habilitation' do
      delegate_to(create(:editor_token).editor)
      habilitation.update!(suspended_at: Time.current)

      expect(access.callers).to be_empty
      expect(open?).to be(false)
    end

    it 'accepts the valid tokens of a delegated editor, not on a closed habilitation' do
      editor_token = create(:editor_token)
      create(:editor_token, editor: editor_token.editor, blacklisted_at: 1.minute.ago)
      delegate_to(editor_token.editor)
      expect(access.callers.map(&:token)).to contain_exactly(token, editor_token)

      habilitation.update!(status: 'archived')
      expect(described_class.new(habilitation, tokens: [], delegated_editors: [editor_token.editor]).callers).to be_empty
    end
  end

  describe 'IP lists' do
    it 'applies the list of the habilitation to all its callers' do
      delegate_to(create(:editor_token).editor)
      expect(access.callers.map(&:ip_filtered?)).to eq([false, false])

      allow_ips('203.0.113.10')
      expect(described_class.new(habilitation.reload, tokens: [token], delegated_editors: habilitation.editor_delegations.map(&:editor)).callers.map(&:ip_filtered?)).to eq([true, true])
    end

    it 'applies the list of any delegated editor to the own tokens, and only its own to an editor token' do
      delegate_to(create(:editor, allowed_ips: ['203.0.113.10']))
      delegate_to(create(:editor_token).editor)

      expect(access.callers.map { |caller| [caller.editor.present?, caller.ip_filtered?] }).to contain_exactly([false, true], [true, false])
    end

    it 'accepts only the IPs that every list holds, down to none' do
      allow_ips('203.0.113.0/24', '198.51.100.20')
      { '203.0.113.10' => %w[203.0.113.10/32], '203.0.0.0/16' => %w[203.0.113.0/24], '192.0.2.10' => [] }.each do |token_ip, accepted|
        token.allowed_ips = [token_ip]

        expect(described_class.new(habilitation.reload, tokens: [token], delegated_editors: []).callers.first.accepted_ips.map { |ip| ip.range.cidr }).to eq(accepted)
      end
    end

    it 'applies both the list of the habilitation and that of the editor to an editor token' do
      delegate_to(create(:editor_token).editor.tap { |editor| editor.update!(allowed_ips: ['203.0.113.10']) })
      allow_ips('203.0.113.0/24')

      expect(access.callers.map { |caller| caller.accepted_ips.map { |ip| ip.range.cidr } }).to eq([%w[203.0.113.0/24], %w[203.0.113.10/32]])
    end

    it 'applies the list of a token to that token only' do
      create(:token, authorization_request: habilitation, intitule: habilitation.intitule)
      token.update!(allowed_ips: ['203.0.113.10'])

      expect(access.callers.map(&:ip_filtered?)).to contain_exactly(true, false)
    end
  end

  describe 'calls from abroad' do
    it 'takes overseas France for France, and an unknown country for neither' do
      expect(described_class.abroad?('DE')).to be(true)
      expect(%w[FR RE TF].any? { |code| described_class.abroad?(code) }).to be(false)
      expect(described_class.abroad?(nil)).to be(false)
    end

    it 'are refused without a list set by an admin, that of a token not counting' do
      token.update!(allowed_ips: ['203.0.113.10'])
      expect(access.refuses_calls_from_abroad?).to be(true)
    end

    it 'are accepted with the list of the habilitation' do
      allow_ips('203.0.113.10')
      expect(access.refuses_calls_from_abroad?).to be(false)
    end

    it 'are accepted when the habilitation is exempted' do
      allow_ips(allow_foreign_ips: true)
      expect(access.refuses_calls_from_abroad?).to be(false)
    end

    it 'are refused while a delegated editor has no list' do
      delegate_to(create(:editor_token).editor.tap { |editor| editor.update!(allowed_ips: ['203.0.113.10']) })
      expect(described_class.new(habilitation, tokens: [token], delegated_editors: habilitation.editor_delegations.map(&:editor)).refuses_calls_from_abroad?).to be(false)

      delegate_to(create(:editor_token).editor)
      expect(access.refuses_calls_from_abroad?).to be(true)
    end
  end
end
