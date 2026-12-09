RSpec.describe SecurityEventRequestLine, type: :controller do
  controller(ApplicationController) do
    def index
      2.times { |index| SecurityEvent.emit('api.request.blocked', target: { type: 'token', id: "jti-#{index}" }, actor: SecurityEvent.api_client_actor) }

      render json: {}, status: :ok
    end
  end

  let(:logstash_output) { StringIO.new }
  let(:logstash_lines) { logstash_output.string.lines.map { |line| JSON.parse(line) } }

  before do
    allow(LogStasher).to receive(:logger).and_return(Logger.new(logstash_output))
  end

  it 'writes one complete request line per security event, numbered from 0' do
    get :index

    expect(logstash_lines).to match([
      include('tags' => ['request'], 'type' => 'siade', 'status' => 200, 'security_event_index' => 0, 'security_events' => [include('target' => { 'type' => 'token', 'id' => 'jti-0' })]),
      include('tags' => ['request'], 'type' => 'siade', 'status' => 200, 'security_event_index' => 1, 'security_events' => [include('target' => { 'type' => 'token', 'id' => 'jti-1' })])
    ])
  end

  it 'repeats the same request line, only security_event_index and security_events differing' do
    get :index

    expect(logstash_lines.map { |line| line.except('security_event_index', 'security_events', '@timestamp') }.uniq.size).to eq(1)
  end

  it 'logs each event with the success outcome when it gives none' do
    get :index

    expect(logstash_lines.map { |line| line['security_events'].sole['details'] }).to all(eq('outcome' => 'success'))
  end
end
