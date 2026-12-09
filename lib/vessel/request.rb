# frozen_string_literal: true

require "addressable/uri"
require "vessel/util"

module Vessel
  # A url to visit and the handler to call with its response.
  class Request
    include Vessel::Util

    # The crawler method a request calls when it names none.
    DEFAULT_HANDLER = :parse

    # @return [Addressable::URI, nil] the url to visit, none for a stub request
    attr_reader :url

    # @return [Symbol, String] the crawler method to call with the response
    attr_reader :handler

    # @return [Hash] the data carried over to the response
    attr_reader :data

    # @return [Numeric] the seconds to wait before visiting the url
    attr_reader :delay

    # @return [Array<Hash>, nil] the cookies to send
    attr_reader :cookies

    # @return [Hash{String => String}, nil] the headers to send
    attr_reader :headers

    # @return [Boolean] whether a url already visited is rejected
    attr_reader :once

    # @param [String, nil] url
    #   The url to visit, none to call the handler without visiting a page.
    # @param [Symbol, String, nil] handler
    #   The crawler method to call with the response, {DEFAULT_HANDLER} when none.
    # @param [Symbol, String, nil] callback
    #   An alias of +handler+.
    # @param [Numeric, Range] delay
    #   The seconds to wait before visiting the url, a random number of them for a range.
    # @param [Array<Hash>, nil] cookies
    #   The cookies to send.
    # @param [Hash{String => String}, nil] headers
    #   The headers to send.
    # @param [Hash, nil] data
    #   The data carried over to the response, deep-copied.
    # @param [Boolean] once
    #   Whether a url already visited is rejected.
    def initialize(url: nil, callback: nil, handler: nil, delay: 0, cookies: nil, headers: nil, data: nil, once: true)
      @url = Addressable::URI.parse(url) if url
      @delay = delay.is_a?(Range) ? rand(delay) : delay
      @cookies = cookies
      @headers = headers
      @handler = handler || callback || DEFAULT_HANDLER
      @data = deep_clone(data) || {}
      @once = once
    end

    alias callback handler

    # @return [Boolean] whether the request has no url to visit
    def stub?
      !url
    end

    # @return [Hash] the +url+, +data+ and +handler+ to build the response with
    def to_handler
      { url: url, data: data, handler: handler }
    end

    # @param [Request] other
    #
    # @return [Boolean] whether both requests have the same attributes
    def ==(other)
      url == other.url &&
        data == other.data &&
        handler == other.handler &&
        delay == other.delay &&
        cookies == other.cookies &&
        headers == other.headers &&
        once == other.once
    end
  end
end
