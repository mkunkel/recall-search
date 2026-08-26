# frozen_string_literal: true

require 'net/http'
require 'uri'
require 'tempfile'

module RecallSearch
  FDA_XLSX_URL = ENV.fetch(
    'FDA_XLSX_URL',
    'https://www.fda.gov/safety/recalls-market-withdrawals-safety-alerts/datatables-data?page&_format=xlsx&search_api_fulltext=&field_regulated_product_field=All&field_terminated_recall=All'
  )

  class FetchError < StandardError; end

  class Fetcher
    def self.download(path: nil)
      uri = URI(FDA_XLSX_URL)
      response = follow_redirects(uri)

      unless response.is_a?(Net::HTTPSuccess)
        raise FetchError, "FDA download failed with HTTP #{response.code}"
      end

      if path
        File.binwrite(path, response.body)
        path
      else
        tempfile = Tempfile.new(['fda-recalls', '.xlsx'])
        tempfile.binmode
        tempfile.write(response.body)
        tempfile.flush
        tempfile
      end
    end

    def self.follow_redirects(uri, limit: 5)
      raise FetchError, 'Too many redirects' if limit.zero?

      response = Net::HTTP.start(uri.host, uri.port, use_ssl: uri.scheme == 'https') do |http|
        request = Net::HTTP::Get.new(uri)
        request['User-Agent'] =
          'Mozilla/5.0 (compatible; recall-search/1.0; +https://www.fda.gov/)'
        request['Accept'] =
          'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet,application/octet-stream,*/*'
        http.request(request)
      end

      case response
      when Net::HTTPSuccess
        response
      when Net::HTTPRedirection
        location = response['location']
        raise FetchError, 'Redirect missing location header' if location.nil? || location.empty?

        follow_redirects(URI.join(uri, location), limit: limit - 1)
      else
        response
      end
    end
  end
end
