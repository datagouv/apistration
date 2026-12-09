class BCN::SourceFolder
  class FileNotFound < StandardError; end

  API_URL = 'https://fichiers.numerique.gouv.fr/api/v1.0'.freeze

  def initialize(folder_id = BCN::Table.source_folder_id)
    @folder_id = folder_id
  end

  def download(filename)
    item = find_item(filename)
    response = get("#{API_URL}/items/#{item.fetch('id')}/download/")
    response = get(response.headers.fetch('location')) if response.status == 302
    response.body
  end

  private

  def find_item(filename)
    url = "#{API_URL}/items/#{@folder_id}/children/?page_size=200"

    while url
      page = JSON.parse(get(url).body)
      item = page.fetch('results').find { |result| result['title'] == filename }
      return item if item

      url = page['next']
    end

    raise FileNotFound, "#{filename} not found in BCN folder #{@folder_id}"
  end

  def get(url)
    response = Faraday.get(url, nil, 'User-Agent' => 'apistration (https://github.com/datagouv/apistration)')
    raise "GET #{url} failed with HTTP #{response.status}" unless [200, 302].include?(response.status)

    response
  end
end
