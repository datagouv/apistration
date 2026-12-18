RSpec.describe AllowedIpsValidator do
  subject(:model) { dummy_class.new(allowed_ips:) }

  let(:dummy_class) do
    Class.new do
      include ActiveModel::Model

      attr_accessor :allowed_ips

      validates :allowed_ips, allowed_ips: true

      def self.name
        'DummyAllowedIps'
      end
    end
  end

  context 'when the list is empty' do
    let(:allowed_ips) { [] }

    it { is_expected.to be_valid }
  end

  context 'when the list is nil' do
    let(:allowed_ips) { nil }

    it { is_expected.to be_valid }
  end

  context 'with valid exact IPs and CIDR ranges' do
    let(:allowed_ips) { ['203.0.113.10', '203.0.113.0/24', '203.0.113.0/28'] }

    it { is_expected.to be_valid }
  end

  context 'with an IPv4-mapped IPv6 address' do
    let(:allowed_ips) { ['::ffff:203.0.113.10'] }

    it { is_expected.to be_valid }
  end

  context 'with an IPv6 range, while the API is reachable over IPv4 only' do
    let(:allowed_ips) { ['203.0.113.10', '2001:41d0:a:1dba::/64'] }

    it 'is refused with a message asking for the public IPv4 of the server' do
      expect(model).not_to be_valid
      expect(model.errors[:allowed_ips]).to contain_exactly(
        "contient une adresse IPv6 (2001:41d0:a:1dba::/64), qui ne correspondra à aucun appel : l'API n'est joignable qu'en IPv4, indiquez l'adresse IPv4 publique de sortie de votre serveur"
      )
    end
  end

  context 'with a single IPv6 address' do
    let(:allowed_ips) { ['2001:db8::1'] }

    it 'is refused as IPv6' do
      expect(model).not_to be_valid
      expect(model.errors.details[:allowed_ips]).to contain_exactly(error: :ipv6_not_supported, count: 1, entries: '2001:db8::1')
    end
  end

  context 'with an IPv4-compatible IPv6 address, which the API never matches either' do
    let(:allowed_ips) { ['::203.0.113.10'] }

    it 'is refused as IPv6' do
      expect(model).not_to be_valid
      expect(model.errors.details[:allowed_ips]).to contain_exactly(error: :ipv6_not_supported, count: 1, entries: '::203.0.113.10')
    end
  end

  context 'with ten IPv6 addresses' do
    let(:allowed_ips) { (0..9).map { |i| "2001:41d0:a:1dba::#{i}" } }

    it 'explains the refusal once, listing every address, to keep the message short enough for a flash' do
      expect(model).not_to be_valid
      expect(model.errors[:allowed_ips]).to contain_exactly(
        "contient des adresses IPv6 (#{allowed_ips.join(', ')}), qui ne correspondront à aucun appel : l'API n'est joignable qu'en IPv4, indiquez l'adresse IPv4 publique de sortie de votre serveur"
      )
    end
  end

  context 'with IPAddr instances' do
    let(:allowed_ips) { [IPAddr.new('203.0.113.10')] }

    it { is_expected.to be_valid }
  end

  context 'with a malformed entry' do
    let(:allowed_ips) { ['999.999.1.1'] }

    it { is_expected.not_to be_valid }
  end

  context 'with a non-IP string' do
    let(:allowed_ips) { ['wat'] }

    it { is_expected.not_to be_valid }
  end

  context 'with an IPv4 range wider than /24' do
    let(:allowed_ips) { ['203.0.0.0/16'] }

    it { is_expected.not_to be_valid }
  end

  context 'with 0.0.0.0/0' do
    let(:allowed_ips) { ['0.0.0.0/0'] }

    it { is_expected.not_to be_valid }
  end

  context 'with an IPv4 range wider than /24 written as IPv4-mapped IPv6' do
    let(:allowed_ips) { ['::ffff:203.0.0.0/112'] }

    it { is_expected.not_to be_valid }
  end

  context 'with private or reserved ranges' do
    %w[10.1.2.3 172.16.5.4 192.168.1.0/24 127.0.0.1 169.254.10.5].each do |entry|
      context "with #{entry}" do
        let(:allowed_ips) { [entry] }

        it { is_expected.not_to be_valid }
      end
    end
  end

  context 'with 10 entries' do
    let(:allowed_ips) { (1..10).map { |i| "203.0.113.#{i}" } }

    it { is_expected.to be_valid }
  end

  context 'with more than 10 entries' do
    let(:allowed_ips) { (1..11).map { |i| "203.0.113.#{i}" } }

    it { is_expected.not_to be_valid }
  end
end
