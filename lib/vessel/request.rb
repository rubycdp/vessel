# frozen_string_literal: true

require "addressable/uri"
require "vessel/util"

module Vessel
  class Request
    include Vessel::Util

    DEFAULT_HANDLER = :parse

    attr_reader :url, :handler, :data, :delay, :cookies, :headers, :once

    def initialize(url: nil, callback: nil, handler: nil, delay: 0, cookies: nil, headers: nil, data: nil, once: true)
      @url = Addressable::URI.parse(url) if url
      @delay = delay.is_a?(Range) ? rand(delay) : delay
      @cookies = cookies
      @headers = headers
      deprecate("callback:", "handler:") if callback
      @handler = handler || callback || DEFAULT_HANDLER
      @data = deep_clone(data) || {}
      @once = once
    end

    # @deprecated Use {#handler}, removed in 1.0.
    #
    # @return [Symbol] the handler
    def callback
      deprecate("callback", "handler")
      handler
    end

    def stub?
      !url
    end

    def to_handler
      { url: url, data: data, handler: handler }
    end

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
