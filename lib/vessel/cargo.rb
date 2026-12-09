# frozen_string_literal: true

require "forwardable"
require "vessel/cargo/fieldable"
require "vessel/cargo/settings"
require "vessel/cargo/callbacks"

module Vessel
  # The base class of a crawler: settings declared on the class, handlers defined as
  # instance methods yielding requests and items.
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

    # @!method css(selector)
    #   @see Response#css
    # @!method at_css(selector)
    #   @see Response#at_css
    # @!method xpath(selector)
    #   @see Response#xpath
    # @!method at_xpath(selector)
    #   @see Response#at_xpath
    # @!method absolute_url(relative, encode: true)
    #   @see Response#absolute_url
    # @!method join_url(head, tail)
    #   @see Response#join_url
    # @!method url_encode(uri)
    #   @see Response#url_encode
    # @!method url_decode(uri)
    #   @see Response#url_decode
    # @!method uri_encode(uri)
    #   @see Response#url_encode
    # @!method uri_decode(uri)
    #   @see Response#url_decode
    # @!method url
    #   @see Response#url
    # @!method data
    #   @see Response#data
    # @!method attempt
    #   @see Response#attempt
    # @!method body
    #   @see Response#body
    # @!method raw
    #   @see Response#raw
    delegate %i[at_css css at_xpath xpath absolute_url join_url
                url url_encode url_decode uri_encode uri_decode
                data attempt body raw] => :response

    # @return [Hash] the settings of the run
    attr_reader :settings

    # @return [String, nil] the crawler's domain
    attr_reader :domain

    # @return [Response, nil] the response the handler is called with
    attr_reader :response

    # @return [Object, nil] the driver's native page
    attr_reader :page

    # @return [Integer, nil] the page size in bytes
    attr_reader :size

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

    # The default handler, called with the responses of the start urls.
    #
    # @yield [*results] Requests to schedule or items to process.
    #
    # @return [void]
    def parse
      raise NotImplementedError
    end

    private

    # Builds a request for a handler to yield, with the delay, the cookies and the
    # headers of the run.
    #
    # @param [String] url
    #   Resolved against the url of the response.
    # @param [Boolean] encode
    #   Whether to encode the url first.
    # @param [Hash] options
    #   Passed to {Request#initialize}.
    #
    # @return [Request]
    def request(url:, encode: true, **options)
      url = absolute_url(url, encode: encode)
      self.class.build_request(url: url, settings: settings, **options)
    end
  end

  # An alias of {Cargo}.
  Crawler = Cargo
end
