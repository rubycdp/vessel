# frozen_string_literal: true

require "vessel/proxy"
require "vessel/util"

module Vessel
  class Cargo
    # The class methods that configure a crawler. Subclasses inherit a copy of the
    # settings of their parent.
    module Settings
      include Vessel::Util

      # The default seconds between two requests.
      DELAY = 0
      # The default start urls, none.
      START_URLS = {}.freeze
      # The default middleware, none.
      MIDDLEWARE = [].freeze
      # The default minimum number of threads.
      MIN_THREADS = 1
      # The default maximum number of threads, one per processor.
      MAX_THREADS = Concurrent.processor_count
      # The default number of times a url is tried on a network error.
      NETWORK_ERROR_ATTEMPTS = 5

      # @return [String, nil] the crawler name, its domain
      def name
        settings[:domain]
      end

      # Sets the domain, the crawler name for the CLI and the default domain of the cookies.
      #
      # @param [String] value
      #
      # @return [void]
      def domain(value)
        settings[:domain] = value
        Vessel.loader.register(name, self)
      end

      # Sets the urls the run starts with.
      #
      # @param [Array<String, Array<String>, Hash{String => Symbol}>] url_handlers
      #   Urls parsed by {Request::DEFAULT_HANDLER}, or a hash of urls and their handlers.
      #
      # @return [void]
      def start_urls(*url_handlers)
        settings[:start_urls] = url_handlers.compact.flatten.inject({}) do |options, url_handler|
          options.merge(url_handler.is_a?(Hash) ? url_handler : { url_handler => Request::DEFAULT_HANDLER })
        end
      end

      # Sets the driver to fetch pages with.
      #
      # @param [Symbol, String] name
      #   +:ferrum+, +:mechanize+ or the name of a custom driver.
      # @param [Hash] options
      #   Passed to the driver.
      #
      # @return [void]
      def driver(name, **options)
        settings[:driver_name] = name.to_sym
        settings[:driver_options] = options
      end

      # Sets the seconds between two requests, only applied with one thread.
      #
      # @param [Numeric, Range] value
      #   A range is sampled for every request.
      #
      # @return [void]
      def delay(value)
        settings[:delay] = value
      end

      # Sets the headers sent with every request.
      #
      # @param [Hash{String => String}] value
      #
      # @return [void]
      def headers(value)
        settings[:headers] = value
      end

      # Adds a cookie sent with every request.
      #
      # @param [String] name
      # @param [String] value
      # @param [String, nil] domain
      #   The crawler's domain when none.
      # @param [String, nil] path
      # @param [Boolean, nil] httponly
      # @param [Boolean, nil] secure
      # @param [Integer, nil] expires
      #
      # @return [void]
      def cookie(name:, value:, domain: nil, path: nil, httponly: nil, secure: nil, expires: nil)
        settings[:cookies] ||= []
        domain ||= settings[:domain]
        cookie = { name: name, value: value, domain: domain, path: path,
                   httponly: httponly, secure: secure, expires: expires }.compact
        settings[:cookies] << cookie
      end

      # Adds cookies sent with every request.
      #
      # @param [Array<Hash>] value
      #   Each with the keywords of {#cookie}.
      #
      # @return [void]
      def cookies(*value)
        value.flatten.each { |c| cookie(**c) }
      end

      # Sets the size of the thread pools that fetch pages and run the middleware.
      #
      # @param [Integer] min
      # @param [Integer] max
      #
      # @return [void]
      def threads(min: MIN_THREADS, max: MAX_THREADS)
        settings[:min_threads] = min
        settings[:max_threads] = max
      end

      # Sets the item pipeline.
      #
      # @param [Array<String>] classes
      #   The names of the {Middleware} classes, in order.
      #
      # @return [void]
      def middleware(*classes)
        settings[:middleware] = classes
      end

      # Sets the proxy rotation the driver takes a proxy from for every page.
      #
      # @param [Class<Proxy>] klass
      #
      # @return [void]
      def proxy(klass)
        settings[:proxy] = klass
      end

      # Blocks the resources matching any of the patterns.
      #
      # @param [Array<Regexp>] patterns
      #
      # @return [void]
      def blacklist(patterns)
        settings[:blacklist] = patterns
      end

      # Blocks the resources matching none of the patterns.
      #
      # @param [Array<Regexp>] patterns
      #
      # @return [void]
      def whitelist(patterns)
        settings[:whitelist] = patterns
      end

      # Sets how many times a url is tried on a network error.
      #
      # @param [Integer] value
      #
      # @return [void]
      def network_error_attempts(value)
        settings[:network_error_attempts] = value.to_i
      end

      # Sets whether the cookies pages set are sent with the next requests.
      #
      # @param [Boolean] value
      #
      # @return [void]
      def allow_cookies(value)
        settings[:allow_cookies] = value
      end

      # Sets the level Vessel logs at during the run, +VESSEL_LOG_LEVEL+ takes
      # precedence over it.
      #
      # @param [Symbol, String] value
      #   +:debug+, +:info+, +:warn+ or +:error+.
      #
      # @return [void]
      def log_level(value)
        settings[:log_level] = value
      end

      # @return [Hash] the settings of the crawler
      def settings
        @settings ||= if superclass.respond_to?(:settings)
                        deep_clone(superclass.settings)
                      else
                        {
                          delay: DELAY, start_urls: START_URLS, middleware: MIDDLEWARE,
                          min_threads: MIN_THREADS, max_threads: MAX_THREADS,
                          driver_name: :ferrum, driver_options: {}, headers: nil,
                          cookies: nil, allow_cookies: true, proxy: nil,
                          blacklist: nil, whitelist: nil, domain: nil,
                          network_error_attempts: NETWORK_ERROR_ATTEMPTS, log_level: nil
                        }
                      end
      end

      def to_domain_name(klass)
        # name&.split("::")&.last&.downcase
        klass.name.gsub(/[a-zA-Z](?=[A-Z])/, '\0 ').downcase.split.map do |value|
          next "." if value == "dot"
          next "-" if value == "dash"

          value
        end.join
      end
    end
  end
end
