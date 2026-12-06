RSpec.describe CNETP::AttestationCotisationsCongesPayesChomageIntemperies::ValidateResponse, type: :validate_response do
  subject { described_class.call(response:) }

  context 'when it is a HTTP OK' do
    let(:response) { instance_double(Net::HTTPOK, code: '200') }

    it { is_expected.to be_a_success }

    its(:errors) { is_expected.to be_empty }
  end

  context 'when it is a unauthorized error' do
    let(:response) { instance_double(Net::HTTPNotFound, code: '401', body: '') }

    it { is_expected.to be_a_failure }

    its(:errors) { is_expected.to include(instance_of(MaintenanceError)) }
  end

  context 'when it is a not found response' do
    let(:response) { instance_double(Net::HTTPNotFound, code: '404', body: '') }

    it { is_expected.to be_a_failure }

    its(:errors) { is_expected.to include(instance_of(NotFoundError)) }
  end

  context 'when CNETP answers a 500 with a Java exception text body' do
    let(:response) do
      instance_double(Net::HTTPInternalServerError, code: '500', body: 'I/O error on POST request for "http://aswas1:8283/": Un hôte distant a rejeté une tentative de connexion (connect).')
    end

    it { is_expected.to be_a_failure }

    its(:errors) { is_expected.to include(instance_of(ProviderInternalServerError)) }
  end

  context 'when it is an another response' do
    let(:response) { instance_double(Net::HTTPBadGateway, code: '502', body: '') }

    it { is_expected.to be_a_failure }

    its(:errors) { is_expected.to include(instance_of(ProviderUnknownError)) }
  end
end
