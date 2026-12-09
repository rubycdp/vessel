# frozen_string_literal: true

require "forwardable"
require "nokogiri"
require "addressable/uri"

module Vessel
  # The page a request loaded, passed to the handler.
  class Response
    extend Forwardable

    # @return [Boolean] whether the url was rejected as already visited
    attr_accessor :rejected

    # @return [Addressable::URI, nil] the url of the request, none for a stub request
    attr_reader :url

    # @return [Hash, nil] the data the request carried over
    attr_reader :data

    # @return [Symbol, String] the crawler method called with the response
    attr_reader :handler

    # @return [Object, nil] the driver's native page
    attr_reader :page

    # @return [Integer] which attempt at the url loaded the page
    attr_reader :attempt

    # @return [Array<Hash>, nil] the cookies of the page, each with +name+, +value+, +domain+,
    #   +path+, +httponly+, +secure+ and +expires+
    attr_reader :cookies

    # @!method css(selector)
    #   @param [String] selector
    #   @return [Array] the nodes matching the CSS selector
    # @!method at_css(selector)
    #   @param [String] selector
    #   @return [Object, nil] the first node matching the CSS selector
    # @!method xpath(selector)
    #   @param [String] selector
    #   @return [Array] the nodes matching the XPath
    # @!method at_xpath(selector)
    #   @param [String] selector
    #   @return [Object, nil] the first node matching the XPath
    delegate %i[xpath css at_xpath at_css] => :page_or_body

    # @param [Symbol, String] handler
    #   The crawler method to call with the response.
    # @param [Addressable::URI, String, nil] url
    #   The url of the request.
    # @param [Hash, nil] data
    #   The data the request carried over.
    # @param [Driver::Page, nil] page
    #   The page the driver loaded.
    # @param [Integer] attempt
    #   Which attempt at the url loaded the page.
    def initialize(handler:, url: nil, data: nil, page: nil, attempt: 1)
      @url = Addressable::URI.parse(url) if url
      @data = data
      @handler = handler
      @attempt = attempt
      @driven_page = page
      @page = @driven_page&.page
      @rejected = false
      @cookies = @driven_page&.cookies&.map do |c|
        {
          name: c.name, value: c.value, domain: c.domain, path: c.path,
          httponly: c.httponly?, secure: c.secure?, expires: c.expires
        }
      end
    end

    alias callback handler

    # Resolves a url against the url of the response.
    #
    # @param [String] relative
    # @param [Boolean] encode
    #   Whether to encode the url first, an encoded one is left as is.
    #
    # @return [String] the absolute url
    def absolute_url(relative, encode: true)
      if encode
        relative = url_decode(relative)
        relative = url_encode(relative)
      end
      join_url(url.to_s, relative)
    end

    # @param [String] head
    # @param [String] tail
    #
    # @return [String] the url joined
    def join_url(head, tail)
      Addressable::URI.join(head, tail).to_s
    end

    # @param [String] uri
    #
    # @return [String] the url percent-encoded
    def url_encode(uri)
      Addressable::URI.encode(uri)
    end
    alias uri_encode url_encode

    # @param [String] uri
    #
    # @return [String] the url percent-decoded
    def url_decode(uri)
      Addressable::URI.unencode(uri)
    end
    alias uri_decode url_decode

    # @return [Nokogiri::HTML::Document] the html of the page parsed
    def body
      @body ||= Nokogiri::HTML(raw)
    end

    # @return [String, nil] the html of the page
    def raw
      @raw ||= @driven_page&.body
    end

    # Waits and reads the html of the page again, for pages that change after loading.
    #
    # @param [Numeric] seconds
    #
    # @return [Nokogiri::HTML::Document] the html of the page parsed
    def sync_body(seconds = 2)
      sleep(seconds)
      @raw = @body = nil
      body
    end

    # Releases the page.
    #
    # @return [void]
    def close
      @driven_page&.close
      @driven_page = @page = nil
    end

    # @return [Boolean] whether the response has no url
    def stub?
      !url
    end

    # @return [Integer, nil] the response status
    def status
      @driven_page&.status
    end

    # @return [Hash{String => String}, nil] the request headers of the page
    def headers
      @driven_page&.headers
    end

    # @return [Integer, nil] the page size in bytes
    def size
      @driven_page&.size
    end

    # @param [Response] other
    #
    # @return [Boolean] whether both responses have the same attributes
    def ==(other)
      url == other.url &&
        data == other.data &&
        handler == other.handler &&
        page == other.page &&
        attempt == other.attempt &&
        cookies == other.cookies
    end

    private

    def page_or_body
      Vessel.page_snapshot ? body : page
    end
  end
end
