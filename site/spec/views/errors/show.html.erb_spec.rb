RSpec.describe 'errors/show' do
  (ActionDispatch::ExceptionWrapper.rescue_responses.values.uniq + %i[internal_server_error forbidden unauthorized]).each do |rescue_response|
    it "titles the error page of a #{rescue_response} with a translated sentence" do
      assign(:rescue_response, rescue_response)

      render

      expect(rendered).to have_no_css('.translation_missing')
      expect(rendered).to have_css('h1', text: /\A\s*[[:upper:]].{5,}/)
    end
  end

  it 'falls back on a generic title for an error without translation' do
    assign(:rescue_response, :im_a_teapot)

    render

    expect(rendered).to have_css('h1', text: 'Une erreur est survenue')
  end
end
