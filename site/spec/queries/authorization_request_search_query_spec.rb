require 'rails_helper'

RSpec.describe AuthorizationRequestSearchQuery do
  let!(:habilitation) { create(:authorization_request, intitule: 'Portail', external_id: '46238', siret: '12000032800019') }

  before { create(:authorization_request, intitule: 'Autre', external_id: '777') }

  def matching(term)
    AuthorizationRequest.matching(term).to_a
  end

  def restrict_habilitation_to(*allowed_ips)
    store_allowed_ips(allowed_ips)
  end

  def store_allowed_ips(value)
    settings = create(:authorization_request_security_settings, authorization_request: habilitation)
    AuthorizationRequestSecuritySettings.where(id: settings.id).update_all(['allowed_ips = CAST(? AS jsonb)', value.to_json])
  end

  def create_token(allowed_ips, *traits)
    create(:token, *traits, authorization_request: habilitation, intitule: 'Portail', allowed_ips:)
  end

  describe 'by IP' do
    it 'finds the habilitation whose own list holds the exact IP' do
      restrict_habilitation_to('203.0.113.5')

      expect(matching(' 203.0.113.5 ')).to eq([habilitation])
      expect(matching('203.0.113.50')).to be_empty
    end

    it 'finds the habilitation whose own list holds a range containing the IP' do
      restrict_habilitation_to('203.0.113.0/28')

      expect(matching('203.0.113.15')).to eq([habilitation])
      expect(matching('203.0.113.16')).to be_empty
    end

    it 'finds the habilitation of an active token allowing the IP, alone or in a range' do
      create_token(['198.51.100.7', '203.0.113.0/28'])

      expect(matching('198.51.100.7')).to eq([habilitation])
      expect(matching('203.0.113.15')).to eq([habilitation])
      expect(matching('203.0.113.16')).to be_empty
    end

    it 'ignores revoked and expired tokens, which let no IP in anymore' do
      create_token(['203.0.113.5'], :blacklisted)
      create_token(['203.0.113.5'], :expired)

      expect(matching('203.0.113.5')).to be_empty
    end

    describe 'of a delegated editor' do
      let(:editor) { create(:editor, allowed_ips: ['203.0.113.0/28']) }

      it 'finds the habilitation delegated to an editor allowing the IP, and that editor' do
        create(:editor_delegation, authorization_request: habilitation, editor:)
        create(:editor, allowed_ips: ['198.51.100.7'])

        expect(matching('203.0.113.5')).to eq([habilitation])
        expect(Editor.allowing_ip('203.0.113.5')).to eq([editor])
      end

      it 'finds them by the IP of an active token of the editor, not of a revoked or expired one' do
        editor.update!(allowed_ips: [])
        create(:editor_delegation, authorization_request: habilitation, editor:)
        create(:editor_token, editor:, allowed_ips: ['198.51.100.7'])
        create(:editor_token, :blacklisted, editor:, allowed_ips: ['198.51.100.8'])
        create(:editor_token, :expired, editor:, allowed_ips: ['198.51.100.8'])

        expect(matching('198.51.100.7')).to eq([habilitation])
        expect(Editor.allowing_ip('198.51.100.7')).to eq([editor])
        expect(matching('198.51.100.8')).to be_empty
      end

      it 'ignores a revoked delegation' do
        create(:editor_delegation, authorization_request: habilitation, editor:, revoked_at: 1.day.ago)

        expect(matching('203.0.113.5')).to be_empty
      end

      it 'finds no editor for a term that is not an IP' do
        editor

        expect([nil, '', '46238', 'portail', '%'].flat_map { |term| Editor.allowing_ip(term).to_a }).to be_empty
      end
    end

    it 'returns once a habilitation allowing the IP in several lists' do
      restrict_habilitation_to('203.0.113.5', '203.0.113.0/28')
      create_token(['203.0.113.5'])
      create_token(['203.0.113.0/28'])
      create(:editor_delegation, authorization_request: habilitation, editor: create(:editor, allowed_ips: ['203.0.113.5']))

      expect(matching('203.0.113.5')).to eq([habilitation])
    end

    it 'searches a range in the ranges that contain it entirely' do
      restrict_habilitation_to('203.0.113.0/28')

      expect(matching('203.0.113.0/29')).to eq([habilitation])
      expect(matching('203.0.113.0/24')).to be_empty
    end

    it 'reads an IPv4 written as IPv6, in the search as in an old list' do
      restrict_habilitation_to('203.0.113.5', '::ffff:198.51.100.0/120')

      expect(matching('::ffff:203.0.113.5')).to eq([habilitation])
      expect(matching('198.51.100.7')).to eq([habilitation])
    end

    it 'skips the malformed entries of an old list' do
      restrict_habilitation_to('not-an-ip', '', nil, '203.0.113.5/99', '203.0.113.5')

      expect(matching('203.0.113.5')).to eq([habilitation])
    end

    it 'does not fail on a list stored as an object' do
      store_allowed_ips('ip' => '203.0.113.5')

      expect(matching('203.0.113.5')).to be_empty
    end
  end

  describe 'by email' do
    %i[demandeur contact_technique contact_metier].each do |role|
      it "finds the habilitation by the email of its #{role}, whatever the case" do
        create(:user_authorization_request_role, role, authorization_request: habilitation, user: create(:user, email: 'camille@example.org'))

        expect(matching('Camille@Example.org')).to eq([habilitation])
        expect(matching('@example.org')).to eq([habilitation])
      end
    end

    it 'returns once a habilitation whose contacts are the same person' do
      user = create(:user, email: 'camille@example.org')
      %i[demandeur contact_technique].each { |role| create(:user_authorization_request_role, role, authorization_request: habilitation, user:) }

      expect(matching('camille@example.org')).to eq([habilitation])
    end

    it 'does not search a word without @ in emails, which would bury the matching titles' do
      create(:user_authorization_request_role, :demandeur, authorization_request: habilitation, user: create(:user, email: 'contact@mairie.example.org'))

      expect(matching('mairie')).to be_empty
    end
  end

  it 'finds the habilitation by DataPass number, as displayed or not, SIRET or title' do
    ['46238', '#46238', '12000032800019', 'portail'].each do |term|
      expect(matching(term)).to eq([habilitation])
    end
  end

  it 'returns everything without a term' do
    expect(matching(nil)).to have_attributes(size: 2)
    expect(matching(' ')).to have_attributes(size: 2)
  end

  ['999.1.1.1', '203.0.113.5/99', 'fe80::1%eth0', '2001:db8::1', '%', '_', '#', '#portail', "\u0000x", "'", '@', '\\'].each do |term|
    it "finds nothing, without failing, for #{term.inspect}" do
      expect(matching(term)).to be_empty
    end
  end

  it 'combines with other scopes, even one filtering on ids' do
    restrict_habilitation_to('203.0.113.5')

    expect(AuthorizationRequest.for_api('particulier').matching('203.0.113.5')).to be_empty
    expect(AuthorizationRequest.where(id: AuthorizationRequest.where(external_id: '777').select(:id)).matching('203.0.113.5')).to be_empty
    expect(AuthorizationRequest.matching('203.0.113.5').for_api('entreprise')).to eq([habilitation])
  end
end
