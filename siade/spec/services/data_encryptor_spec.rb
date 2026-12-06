RSpec.describe DataEncryptor do
  describe '#encrypt' do
    subject { described_class.new(data).encrypt }

    let(:crypto) { GPGME::Crypto.new }
    let(:data) { 'data' }

    it 'creates a valid gpg encrypt data' do
      crypto.decrypt(subject) do |signature|
        expect(signature).to be_valid
        expect(signature.from).to include('ci@example.com')
      end
    end
  end

  describe '#decrypt' do
    subject { described_class.new(data).decrypt.to_s }

    let(:data) { described_class.new('data').encrypt.read }

    it 'can descrypt encrypted data' do
      expect(subject).to eq('data')
    end
  end

  describe 'passphrase callback given to GPGME' do
    subject(:passphrase_callback) { described_class.new('data').method(:passphrase_callback) }

    it 'writes the signer passphrase to the descriptor owned by GPGME and leaves it open after garbage collection' do
      reader, writer = IO.pipe

      passphrase_callback.call(nil, nil, nil, 0, writer.fileno)
      GC.start(full_mark: true, immediate_sweep: true)

      expect { writer.write("still open\n") }.not_to raise_error
      writer.close
      expect(reader.read).to eq("#{described_class.signer_info[:signer_passphrase]}\nstill open\n")
    end
  end
end
