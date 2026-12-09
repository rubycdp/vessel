# frozen_string_literal: true

require "net/http"

class NetHttpDriver < Vessel::Driver
  driver_name :net_http

  def start; end

  def stop; end

  def create_page(**) = NetHttpPage.new
end

class NetHttpPage < Vessel::Driver::Page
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
