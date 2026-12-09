# frozen_string_literal: true

require "forwardable"
require "vessel/cargo/fieldable"
require "vessel/cargo/settings"
require "vessel/cargo/callbacks"

module Vessel
  class Cargo
    # Runs the crawler with a copy of its settings, the class settings are left
    # unchanged.
    #
    # @param [Hash, nil] settings
    #   Merged on top of the class settings for this run only.
    #
    # @yield [item] Used instead of the crawler's middleware when given.
    # @yieldparam [Hash] item
    #
    # @return [Engine] the engine after the run ended
    def self.run(settings = nil, &)
      Engine.run(self, settings, &)
    end

    # @param [String, nil] url
    # @param [Hash] settings
    #   The settings to take the delay, the cookies and the headers from.
    # @param [Hash] options
    #   Passed to {Request#initialize}.
    #
    # @return [Request]
    def self.build_request(url:, settings: self.settings, **options)
      Request.new(url: url,
                  delay: settings[:delay],
                  cookies: settings[:cookies],
                  headers: settings[:headers],
                  **options)
    end

    # @param [Hash] settings
    #   The settings to take the start urls from.
    #
    # @return [Request, Array<Request>] the requests the run starts with
    def self.start_requests(settings = self.settings)
      return build_request(url: nil, settings: settings) if settings[:start_urls].empty?

      settings[:start_urls].map { |u, h| build_request(url: u, handler: h, settings: settings) }
    end

    include Callbacks
    include Fieldable
    extend Settings
    extend Forwardable

    delegate %i[at_css css at_xpath xpath absolute_url join_url
                url url_encode url_decode
                data attempt body raw] => :response

    attr_reader :settings, :domain, :response, :page, :size

    # @param [Response, nil] response
    #   The response the handler is called with, none for the callbacks.
    # @param [Hash] settings
    #   The settings of the run.
    def initialize(response = nil, settings: self.class.settings)
      @settings = settings
      @domain = settings[:domain]
      @response = response
      @page = response&.page
      @size = response&.size
    end

    def parse
      raise NotImplementedError
    end

    # @deprecated Use {#url_encode}, removed in 1.0.
    #
    # @param [String] uri
    #
    # @return [String] the encoded url
    def uri_encode(uri)
      Util.deprecate("uri_encode", "url_encode")
      url_encode(uri)
    end

    # @deprecated Use {#url_decode}, removed in 1.0.
    #
    # @param [String] uri
    #
    # @return [String] the decoded url
    def uri_decode(uri)
      Util.deprecate("uri_decode", "url_decode")
      url_decode(uri)
    end

    private

    def request(url:, encode: true, **options)
      url = absolute_url(url, encode: encode)
      self.class.build_request(url: url, settings: settings, **options)
    end
  end
end
