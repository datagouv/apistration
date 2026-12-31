RSpec.describe SecurityReview do
  let!(:habilitation) { create(:authorization_request, :validated, demarche: 'demarche-libre') }
  let(:token) { habilitation.tokens.first }

  before { DailyCallCount.window.each { |day| CountedDay.record(day) } }

  def problems(namespace: 'entreprise')
    described_class.new(namespace).entries.find { |entry| entry.authorization_request == habilitation }&.problems.to_a.map(&:key)
  end

  def called_from(ip_address, country_code: 'FR', calls_count: 10, **)
    create(:daily_call_count, authorization_request: habilitation, token_id: token.id, ip: ip_address, country_code:, calls_count:, **)
  end

  def allow_ips(*allowed_ips, **)
    create(:authorization_request_security_settings, authorization_request: habilitation, allowed_ips:, **)
  end

  def ignore(problem, **)
    create(:ignored_security_problem, authorization_request: habilitation, problem:, **)
  end

  describe 'habilitations reviewed' do
    it 'covers the validated ones with a valid token, on their own API only' do
      expect(problems).to eq(%w[no_ip_list])
      expect(problems(namespace: 'particulier')).to be_empty
    end

    it 'leaves out the ones that cannot call: suspended, revoked with its tokens, or without a valid token' do
      habilitation.update!(suspended_at: Time.current)
      expect(problems).to be_empty

      habilitation.update!(suspended_at: nil)
      token.update!(blacklisted_at: 1.day.ago)
      expect(problems).to be_empty

      token.update!(blacklisted_at: nil)
      habilitation.revoke!
      expect(problems).to be_empty
    end

    it 'keeps an archived one whose token still works, as after a new version on DataPass' do
      called_from('198.51.100.20', country_code: 'DE', calls_count: 9000)
      expect { habilitation.archive! }.not_to change { problems }.from(%w[foreign_calls no_ip_list])

      token.update!(blacklisted_at: 1.day.ago)
      expect(problems).to be_empty
    end

    it 'covers one without a token when its editor has a valid editor token' do
      token.update!(blacklisted_at: 1.day.ago)
      delegation = create(:editor_delegation, authorization_request: habilitation)
      expect(problems).to be_empty

      create(:editor_token, editor: delegation.editor)
      expect(problems).to eq(%w[no_ip_list])

      delegation.update!(revoked_at: Time.current)
      expect(problems).to be_empty
    end
  end

  describe 'to follow up' do
    it 'always shows a flagged habilitation, even suspended and without any other problem' do
      habilitation.update!(needs_follow_up: true, follow_up_note: 'Revoir en janvier', suspended_at: Time.current)
      expect(problems).to eq(%w[follow_up])

      habilitation.update!(needs_follow_up: false)
      expect(problems).to be_empty
    end
  end

  describe 'calls from abroad' do
    before { called_from('198.51.100.20', country_code: 'DE', calls_count: 1) }

    it 'is raised from a single call' do
      expect(problems).to eq(%w[foreign_calls no_ip_list])
    end

    it 'is settled by an IP list on the habilitation' do
      allow_ips('198.51.100.20')

      expect(problems).to be_empty
    end

    it 'is settled by the IP list of a delegated editor' do
      create(:editor_delegation, authorization_request: habilitation, editor: create(:editor, allowed_ips: ['198.51.100.20']))

      expect(problems).to be_empty
    end

    it 'is not settled while another delegated editor can call without an IP list' do
      create(:editor_delegation, authorization_request: habilitation, editor: create(:editor, allowed_ips: ['198.51.100.20']))
      create(:editor_delegation, authorization_request: habilitation, editor: create(:editor_token, allowed_ips: ['203.0.113.10']).editor)

      expect(problems).to eq(%w[foreign_calls])
    end

    it 'is settled by accepting calls from abroad, which leaves the missing list' do
      allow_ips(allow_foreign_ips: true)

      expect(problems).to eq(%w[no_ip_list])
    end

    it 'is not settled by a list on the token, which siade does not count' do
      token.update!(allowed_ips: ['198.51.100.20'])

      expect(problems).to eq(%w[foreign_calls])
    end

    it 'comes back once ignored when a call comes from another country' do
      ignore('foreign_calls', known_facts: %w[DE])
      expect(problems).to eq(%w[no_ip_list])

      called_from('203.0.113.30', country_code: 'IE')
      expect(problems).to eq(%w[foreign_calls no_ip_list])
    end
  end

  it 'does not take overseas France nor an unknown country for abroad' do
    called_from('198.51.100.20', country_code: 'RE')
    called_from('198.51.100.21', country_code: nil)

    expect(problems).to eq(%w[no_ip_list])
  end

  describe 'range too wide' do
    it 'is raised beyond /24' do
      settings = allow_ips('203.0.113.0/24')
      expect(problems).to be_empty

      settings.update!(allowed_ips: ['203.0.112.0/20'])
      expect(problems).to eq(%w[wide_range])
    end

    it 'is raised for the range of a delegated editor, unless the habilitation has its own list' do
      editor = build(:editor, allowed_ips: ['203.0.112.0/20']).tap { |wide| wide.save!(validate: false) }
      create(:editor_delegation, authorization_request: habilitation, editor:)
      expect(problems).to eq(%w[wide_range])

      allow_ips('203.0.113.10')
      expect(problems).to be_empty
    end

    it 'is not raised for the range of an editor that cannot call' do
      token.update!(blacklisted_at: 1.day.ago)
      wide = build(:editor, allowed_ips: ['203.0.112.0/20']).tap { |editor| editor.save!(validate: false) }
      calling = create(:editor_token).editor.tap { |editor| editor.update!(allowed_ips: ['203.0.113.10']) }
      [wide, calling].each { |editor| create(:editor_delegation, authorization_request: habilitation, editor:) }

      expect(problems).to be_empty
    end

    it 'is raised for an IPv6 range that holds every IPv4 address' do
      settings = allow_ips('203.0.113.10')
      settings.allowed_ips = ['::/48']
      settings.save!(validate: false)

      expect(problems).to eq(%w[wide_range])
    end

    it 'is raised for the range of a token without any list set by an admin' do
      IPAddr.new('203.0.112.0/20').then { |range| token.tap { |wide| wide.allowed_ips = [range] }.save!(validate: false) }
      expect(problems).to eq(%w[wide_range])

      allow_ips('203.0.113.10')
      expect(problems).to be_empty
    end

    it 'is not raised for a range that a narrower list of the token restricts' do
      allow_ips('203.0.112.0/20')
      token.update!(allowed_ips: ['203.0.113.10'])

      expect(problems).to be_empty
    end

    it 'comes back once ignored when an editor can call from the same range' do
      token.tap { |wide| wide.allowed_ips = [IPAddr.new('203.0.112.0/20')] }.save!(validate: false)
      ignore('wide_range', known_facts: ['203.0.112.0/20'])
      expect(problems).to be_empty

      editor_token = build(:editor_token, allowed_ips: ['203.0.112.0/20']).tap { |wide| wide.save!(validate: false) }
      create(:editor_delegation, authorization_request: habilitation, editor: editor_token.editor)
      expect(problems).to eq(%w[wide_range])
    end

    it 'comes back once ignored when the range changes' do
      settings = allow_ips('203.0.112.0/20')
      ignore('wide_range', known_facts: ['203.0.112.0/20'])
      expect(problems).to be_empty

      settings.update!(allowed_ips: ['203.0.0.0/16'])
      expect(problems).to eq(%w[wide_range])
    end
  end

  describe 'token without calls' do
    before { token.update!(created_at: 91.days.ago) }

    it 'is raised when nothing called for 90 days' do
      expect(problems).to eq(%w[silent_token no_ip_list])

      called_from('192.0.2.10')
      expect(problems).to eq(%w[no_ip_list])
    end

    it 'is raised next to a token that is used' do
      used = create(:token, authorization_request: habilitation, intitule: habilitation.intitule, created_at: 91.days.ago)
      called_from('192.0.2.10', token_id: used.id)

      expect(problems).to eq(%w[silent_token no_ip_list])
      expect(described_class.new('entreprise').entries.first.problem('silent_token')).to have_attributes(silent_tokens: [token], facts: ["#{token.id} #{token.exp}"])
    end

    it 'is raised for the old token of a client whose editor now makes the calls' do
      editor_token = create(:editor_token)
      create(:editor_delegation, authorization_request: habilitation, editor: editor_token.editor)
      called_from('192.0.2.10', token_id: editor_token.id)

      expect(problems).to include('silent_token')
    end

    it 'comes back once ignored when the token is extended' do
      ignore('no_ip_list', known_facts: [token.id])
      ignore('silent_token', known_facts: ["#{token.id} #{token.exp}"])
      expect(problems).to be_empty

      token.update!(exp: token.exp + 1.year.to_i)
      expect(problems).to eq(%w[silent_token])
    end

    it 'gives the end of a token to be banned, not its later expiration' do
      token.update!(blacklisted_at: 10.days.from_now)

      expect(described_class.new('entreprise').entries.first.problem('silent_token').end_of_validity(token.reload)).to eq(10.days.from_now.to_date)
    end

    it 'waits for a recent token to be used' do
      token.update!(created_at: 10.days.ago)

      expect(problems).to eq(%w[no_ip_list])
    end

    it 'is not raised while the 90 days are not all counted' do
      CountedDay.find(40.days.ago.to_date).destroy!

      expect(problems).to eq(%w[no_ip_list])
    end
  end

  describe 'editor to link' do
    let!(:editor) { create(:editor, allowed_ips: ['192.0.2.0/24'], form_uids: %w[demarche-editeur]) }

    it 'is raised by the demarche of an editor, until it is delegated' do
      habilitation.update!(demarche: 'demarche-editeur')
      expect(problems).to eq(%w[unlinked_editor no_ip_list])

      create(:editor_delegation, authorization_request: habilitation, editor:)
      expect(problems).to be_empty
    end

    it 'is raised when half of the calls come from the IPs of an editor, until it is delegated' do
      called_from('192.0.2.10', calls_count: 5)
      other_calls = called_from('198.51.100.20', calls_count: 6)
      expect(problems).to eq(%w[no_ip_list])

      other_calls.update!(calls_count: 5)
      expect(problems).to eq(%w[unlinked_editor no_ip_list])

      create(:editor_delegation, authorization_request: habilitation, editor:)
      expect(problems).to be_empty
    end

    it 'comes back once ignored when another editor is likely' do
      called_from('192.0.2.10')
      ignore('unlinked_editor', known_facts: [editor.id])
      expect(problems).to eq(%w[no_ip_list])

      create(:editor, allowed_ips: ['192.0.2.10'])
      expect(problems).to eq(%w[unlinked_editor no_ip_list])
    end
  end

  describe 'no IP list' do
    it 'is settled by a list on each valid token, not on some of them' do
      second_token = create(:token, authorization_request: habilitation, intitule: habilitation.intitule)
      token.update!(allowed_ips: ['192.0.2.10'])
      expect(problems).to eq(%w[no_ip_list])

      second_token.update!(allowed_ips: ['192.0.2.11'])
      expect(problems).to be_empty
    end

    it 'is settled for the own tokens of the habilitation by the list of a delegated editor, until the delegation is revoked' do
      create(:editor_delegation, authorization_request: habilitation, editor: create(:editor))
      expect(problems).to eq(%w[no_ip_list])

      delegation = create(:editor_delegation, authorization_request: habilitation, editor: create(:editor, allowed_ips: ['192.0.2.10']))
      expect(problems).to be_empty

      delegation.update!(revoked_at: Time.current)
      expect(problems).to eq(%w[no_ip_list])
    end

    it 'is settled by the list of the editor when only the editor can call' do
      token.update!(blacklisted_at: 1.day.ago)
      editor = create(:editor_token).editor
      create(:editor_delegation, authorization_request: habilitation, editor:)
      expect(problems).to eq(%w[no_ip_list])

      editor.update!(allowed_ips: ['192.0.2.10'])
      expect(problems).to be_empty
    end

    it 'comes back once ignored when another token of the same editor loses its list' do
      token.update!(blacklisted_at: 1.day.ago)
      open_token = create(:editor_token)
      listed_token = create(:editor_token, editor: open_token.editor, allowed_ips: ['203.0.113.10'])
      create(:editor_delegation, authorization_request: habilitation, editor: open_token.editor)
      ignore('no_ip_list', known_facts: [open_token.id])
      expect(problems).to be_empty

      open_token.update!(allowed_ips: ['203.0.113.10'])
      listed_token.update!(allowed_ips: [])
      expect(problems).to eq(%w[no_ip_list])
    end

    it 'comes back once ignored when another editor can call without a list' do
      ignore('no_ip_list', known_facts: [token.id])
      expect(problems).to be_empty

      create(:editor_delegation, authorization_request: habilitation, editor: create(:editor_token).editor)
      expect(problems).to eq(%w[no_ip_list])
    end
  end

  it 'lists the most serious problem first, then the habilitations calling the most' do
    called_from('192.0.2.10', calls_count: 1)
    busy = create(:authorization_request, :validated)
    create(:daily_call_count, authorization_request: busy, calls_count: 50)
    foreign = create(:authorization_request, :validated)
    create(:daily_call_count, authorization_request: foreign, country_code: 'US', calls_count: 1)

    expect(described_class.new('entreprise').entries.map(&:authorization_request)).to eq([foreign, busy, habilitation])
  end
end
