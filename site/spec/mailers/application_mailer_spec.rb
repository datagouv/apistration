RSpec.describe ApplicationMailer do
  let(:unreachable_smtp_relay) do
    Class.new do
      def initialize(_settings); end

      def deliver!(_mail)
        raise Errno::EHOSTUNREACH, 'connect(2) for "smtp-relay.brevo.com" port 587'
      end
    end
  end

  let(:mailer) do
    relay = unreachable_smtp_relay
    stub_const('PingMailer', Class.new(APIEntrepriseMailer) do
      self.delivery_method = relay

      def ping
        mail(to: 'user@example.com', body: 'Ping')
      end
    end)
  end

  it 'reschedules a mail whose delivery hits an unreachable SMTP relay instead of losing it' do
    mailer.ping.deliver_later

    expect { perform_enqueued_jobs(only: mailer.delivery_job) }.not_to raise_error

    expect(mailer.delivery_job).to have_been_enqueued.at(a_value_within(5.seconds).of(3.seconds.from_now))
  end
end
