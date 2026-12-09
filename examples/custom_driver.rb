# frozen_string_literal: true

require "json"
require "net/http"
require "vessel"

class NetHttpDriver < Vessel::Driver
  driver_name :net_http

  def start; end

  def stop; end

  def create_page(**) = Page.new

  class Page < Vessel::Driver::Page
    attr_accessor :headers
    attr_reader :page, :body, :status, :current_url

    def go_to(url)
      response = Net::HTTP.get_response(URI(url), headers.to_h)
      @current_url = url
      @status = response.code.to_i
      @body = response.body
      @page = Nokogiri::HTML(body)
    end

    def close
      @page = nil
    end

    def size = body.bytesize

    def cookies = []

    def cookies=(_cookies); end

    def blacklist=(_patterns); end

    def whitelist=(_patterns); end
  end
end

class LoveQuotes < Vessel::Cargo
  domain "quotes.toscrape.com"
  start_urls "https://quotes.toscrape.com/tag/love/"
  driver :net_http
  headers "User-Agent" => "Vessel example"

  def parse
    css("div.quote").each do |quote|
      yield({ author: quote.at_css("small.author").text, text: quote.at_css("span.text").text })
    end

    next_page = at_css("li.next a")
    yield request(url: next_page.attribute("href").to_s) if next_page
  end
end

quotes = []
LoveQuotes.run { |q| quotes << q }
puts JSON.pretty_generate(quotes)
