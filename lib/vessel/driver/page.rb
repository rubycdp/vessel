# frozen_string_literal: true

module Vessel
  class Driver
    # The page a driver creates for every request. A custom driver returns a subclass
    # from {Driver#create_page} implementing all of the methods below.
    class Page
      # Loads the url.
      #
      # @param [String] url
      #
      # @raise [StandardError] a network error the driver lists to be retried
      #
      # @return [void]
      def go_to(url)
        raise NotImplementedError
      end

      # Releases the page.
      #
      # @return [void]
      def close
        raise NotImplementedError
      end

      # @return [Object, nil] the native page answering +css+, +at_css+, +xpath+ and +at_xpath+
      def page
        raise NotImplementedError
      end

      # @return [String, nil] the html of the page
      def body
        raise NotImplementedError
      end

      # @return [Integer, nil] the response status
      def status
        raise NotImplementedError
      end

      # @return [Integer, nil] the page size in bytes
      def size
        raise NotImplementedError
      end

      # @return [String, nil] the url of the page
      def current_url
        raise NotImplementedError
      end

      # @return [Hash{String => String}, nil] the request headers
      def headers
        raise NotImplementedError
      end

      # Sets the request headers.
      #
      # @param [Hash{String => String}] headers
      #
      # @return [void]
      def headers=(headers)
        raise NotImplementedError
      end

      # @return [Array<#name, #value, #domain, #path, #httponly?, #secure?, #expires>]
      #   the cookies of the page
      def cookies
        raise NotImplementedError
      end

      # Sets the cookies to send.
      #
      # @param [Array<Hash>] cookies
      #   The +name+, +value+, +domain+ and +path+ of every cookie, with +httponly+,
      #   +secure+ and +expires+ when set.
      #
      # @return [void]
      def cookies=(cookies)
        raise NotImplementedError
      end

      # Blocks the resources matching any of the patterns.
      #
      # @param [Array<Regexp>] patterns
      #
      # @return [void]
      def blacklist=(patterns)
        raise NotImplementedError
      end

      # Blocks the resources matching none of the patterns.
      #
      # @param [Array<Regexp>] patterns
      #
      # @return [void]
      def whitelist=(patterns)
        raise NotImplementedError
      end

      def full_response
        [status, headers, body]
      end
    end
  end
end
