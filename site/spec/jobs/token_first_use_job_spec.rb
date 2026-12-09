require 'rails_helper'

RSpec.describe TokenFirstUseJob do
  subject(:perform) { described_class.perform_now }

  let(:token) { create(:token, used: false, created_at: 1.hour.ago) }

  context 'when a token made its first calls' do
    before do
      create(:access_log, token:, timestamp: 3.minutes.ago)
      create(:access_log, token:, timestamp: 8.minutes.ago)
    end

    it 'emits the first use at the time of the earliest call, with the DataPass id' do
      expect { perform }.to emit_security_event('token.api_token.first_used').with(
        actor: { email: nil, role: 'api_client' },
        target: { type: 'token', id: token.id, datapass_id: token.authorization_request.external_id },
        details: { first_used_at: be_within(1.second).of(8.minutes.ago), datapass_id: token.authorization_request.external_id }
      )
    end

    it 'logs the first use on a security_event line with the schema of a request line, its request fields null' do
      logstash_output = StringIO.new
      allow(LogStasher).to receive(:logger).and_return(Logger.new(logstash_output))

      perform

      security_event_line = logstash_output.string.lines.map { |line| JSON.parse(line) }.select { |line| line['tags'] == ['security_event'] }.sole
      expect(security_event_line).to include(
        'tags' => ['security_event'],
        'request_id' => nil,
        'path' => nil,
        'security_event_index' => 0,
        'security_events' => [include('event' => 'token.api_token.first_used', 'details' => include('outcome' => 'success'))]
      )
    end

    it 'emits the first use only once' do
      events = SecurityEventRecorder.new.record do
        described_class.perform_now
        create(:access_log, token:)
        described_class.perform_now
      end

      expect(events.pluck(:event)).to eq(['token.api_token.first_used'])
    end

    it 'emits the first use even when the token was displayed as used before the job ran' do
      token.used?

      expect { perform }.to emit_security_event('token.api_token.first_used')
    end
  end

  it 'emits the first use of a token called 35 days ago and expired since' do
    expired_token = create(:token, used: false, created_at: 40.days.ago, exp: 20.days.ago.to_i)
    create(:access_log, token: expired_token, timestamp: 35.days.ago)

    expect { perform }.to emit_security_event('token.api_token.first_used').with(
      details: hash_including(first_used_at: be_within(1.second).of(35.days.ago))
    )
  end

  it 'emits the first use of the token a contact created to replace a banned token already used' do
    banned_token = create(:token, used: true, created_at: 2.months.ago)
    Admin::Tokens::Ban.call(token: banned_token, admin: create(:user, :admin), namespace: 'entreprise')
    replacement_token = create(:token, authorization_request: banned_token.authorization_request)
    create(:access_log, token: replacement_token, timestamp: 1.minute.from_now)

    expect { perform }.to emit_security_event('token.api_token.first_used').with(
      target: { type: 'token', id: replacement_token.id, datapass_id: replacement_token.authorization_request.external_id }
    )
  end

  it 'emits nothing for a token never called' do
    token

    expect { perform }.not_to emit_security_event('token.api_token.first_used')
  end

  it 'emits nothing for a token already known as used before the tracking started' do
    create(:access_log, token: create(:token, used: true))

    expect { perform }.not_to emit_security_event('token.api_token.first_used')
  end
end
