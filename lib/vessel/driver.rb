# frozen_string_literal: true

require "net/http"
require "vessel/driver/page"
require "vessel/driver/registry"

module Vessel
  # The base class of the drivers that load pages, see {Page} for the pages they create.
  class Driver
    # Registers the driver under a name for the +driver+ setting.
    #
    # @param [Symbol] name
    #
    # @return [void]
    def self.driver_name(name)
      Registry.instance.register(name, self)
    end

    # @return [Array<Class<Exception>>] the errors that are retried as network errors
    def self.direct_network_errors
      [
        ::Net::HTTPFatalError,
        ::Net::ReadTimeout,
        ::Net::OpenTimeout,
        ::SocketError,
        ::Errno::ECONNRESET
      ].freeze
    end

    # @return [Array<Class<Exception>>] the errors that are retried as network
    #   errors when they are the +cause+ of the raised one
    def self.indirect_network_errors
      [].freeze
    end

    # @return [Object, nil] the browser the driver started, if it uses one
    attr_reader :browser

    # @return [Hash] the crawler's settings
    attr_reader :settings

    # @return [Proxy, nil] the proxy rotation from the +proxy+ setting
    attr_reader :proxy

    # @param [Hash] settings
    #   The crawler's settings.
    def initialize(settings)
      @last_request = nil
      @settings = settings
      @visited_urls = Concurrent::Map.new { 0 }
      @proxy = settings[:proxy]&.new
      start
    end

    # Starts the browser or the client.
    #
    # @return [void]
    def start
      raise NotImplementedError
    end

    # Stops the browser or the client.
    #
    # @return [void]
    def stop
      raise NotImplementedError
    end

    # @param [Hash, nil] proxy
    #   The +host+, +port+, +user+ and +password+ of the proxy to load the page through.
    #
    # @return [Page] a new page
    def create_page(proxy: nil)
      raise NotImplementedError
    end

    # Stops and starts the browser or the client.
    #
    # @return [void]
    def restart
      stop
      start
    end

    # Loads the request's url in a new page, retrying it on a network error up to
    # +network_error_attempts+ times. A url already visited is rejected unless the
    # request sets +once: false+.
    #
    # @param [Request] request
    #
    # @return [Array(Response, Request), Array(Response, Request, StandardError)]
    #   the response and the request, and the error when the request failed
    def go_to(request)
      url = request.url.to_s
      response = Response.new(**request.to_handler)
      return [response, request] if request.stub?

      # The url is registered before the page is created, otherwise threads
      # racing for the same url all pass the check and visit it in parallel.
      attempt = visit(url)
      if request.once && attempt > 1
        Logger.info("Driver: rejecting #{url} visited #{attempt - 1} time(s)")
        response.rejected = true
        return [response, request]
      end

      begin
        page = prepare_page(request)
        delay(request.delay)
        Logger.info("Driver: visiting #{url}, last_request = #{@last_request.to_i}")
        page.go_to(url)
        @last_request = Time.now.to_i
        response = Response.new(page: page, attempt: attempt, **request.to_handler)
        [response, request]
      rescue StandardError => e
        discard(page)
        if network_error?(e)
          Logger.error("Driver: network issue for #{url}, attempt ##{attempt}")
          Logger.error("Driver: #{e.class}: #{e.message}")
          if attempt < settings[:network_error_attempts]
            attempt = visit(url)
            retry
          end
        end

        [response, request, e]
      end
    end

    private

    def visit(url)
      @visited_urls.compute(url) { |v| v.to_i + 1 }
    end

    def proxy_options
      options = proxy&.next
      Logger.debug("Driver: setting proxy #{options[:host]}:#{options[:port]}") if options
      options
    end

    def delay(delay)
      # Delay is set between requests when we don't want to bombard server with them.
      # So it requires a crawler to be single threaded. Otherwise it doesn't make sense.
      return if settings[:max_threads] > 1
      return unless @last_request

      begin
        interval = @last_request + delay - Time.now.to_i
        raise if interval.positive?
      rescue RuntimeError
        sleep(interval)
        retry
      end
    end

    def prepare_page(request)
      page = create_page(proxy: proxy_options)
      page.blacklist = settings[:blacklist] if settings[:blacklist]
      page.whitelist = settings[:whitelist] if settings[:whitelist]
      page.headers = request.headers if request.headers
      page.cookies = request.cookies if request.cookies
      page
    end

    def discard(page)
      page&.close
    rescue StandardError => e
      Logger.error("Driver: couldn't close the page, #{e.class}: #{e.message}")
    end

    def network_error?(error)
      self.class.direct_network_errors.include?(error.class) ||
        self.class.indirect_network_errors.include?(error.cause.class)
    end
  end
end
