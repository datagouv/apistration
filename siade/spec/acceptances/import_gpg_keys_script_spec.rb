require 'open3'

RSpec.describe 'bin/import_gpg_keys.sh' do
  include FakeExecutablesHelper

  subject(:import) do
    run_with_fake_executables(
      'bin/import_gpg_keys.sh',
      'gpg2' => <<~BASH,
        case "$*" in
          *--import*) exit #{import_status} ;;
          *--list-keys*) echo "#{listed_key}"; exit #{listing_status} ;;
          *--gen-key*) echo "key generated"; exit #{generation_status} ;;
        esac
      BASH
      'gpg-connect-agent' => 'cat > /dev/null'
    )
  end

  let(:output) { import.first }
  let(:status) { import.last }

  let(:signer_email) { YAML.load_file(Rails.root.join('config/encrypt_data_signer_data.yml'))['shared']['signer_email'] }
  let(:import_status) { 0 }
  let(:listing_status) { 0 }
  let(:generation_status) { 0 }
  let(:listed_key) { signer_email }

  it 'succeeds without generating a key when the signer key is there' do
    expect(status).to be_success
    expect(output).not_to include('key generated')
  end

  context 'when the machine does not have the signer key' do
    let(:listed_key) { '' }

    it 'generates it' do
      expect(status).to be_success
      expect(output).to include('key generated')
    end
  end

  context 'when a public key cannot be imported' do
    let(:import_status) { 2 }

    it 'fails' do
      expect(status).not_to be_success
    end
  end

  context 'when the known keys cannot be listed' do
    let(:listing_status) { 2 }

    it 'fails without generating a key' do
      expect(status).not_to be_success
      expect(output).not_to include('key generated')
    end
  end

  context 'when the signer key cannot be generated' do
    let(:listed_key) { '' }
    let(:generation_status) { 2 }

    it 'fails' do
      expect(status).not_to be_success
    end
  end
end
