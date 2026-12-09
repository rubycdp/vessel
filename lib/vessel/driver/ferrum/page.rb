# frozen_string_literal: true

require "forwardable"

module Vessel
  class Driver
    module Ferrum
      # A Ferrum page in a browser context disposed with it.
      class Page < Page
        extend Forwardable

        delegate %i[css at_css xpath at_xpath go_to] => :page

        # @return [::Ferrum::Page] the native page
        attr_reader :page

        # @param [::Ferrum::Page] page
        # @param [::Ferrum::Context] context
        #   The browser context of the page.
        def initialize(page, context:)
          super()
          @page = page
          @context = context
        end

        # (see Vessel::Driver::Page#close)
        def close
          page.close
          @context.dispose
        end

        # (see Vessel::Driver::Page#headers=)
        def headers=(headers)
          return unless headers

          page.headers.set(headers)
        end

        # (see Vessel::Driver::Page#headers)
        def headers
          page.headers.get
        end

        # (see Vessel::Driver::Page#cookies=)
        def cookies=(cookies)
          cookies.each { |c| page.cookies.set(c) }
        end

        # (see Vessel::Driver::Page#cookies)
        def cookies
          page.cookies.to_a
        end

        # (see Vessel::Driver::Page#body)
        def body
          page.html
        end

        # (see Vessel::Driver::Page#current_url)
        def current_url
          page.url
        end

        # (see Vessel::Driver::Page#status)
        def status
          page.network.status
        end

        # (see Vessel::Driver::Page#size)
        def size
          page.network.traffic.map do |req|
            [req.response&.body_size, req.response&.headers_size]
          end.flatten.compact.inject(&:+)
        end

        # (see Vessel::Driver::Page#blacklist=)
        def blacklist=(patterns)
          page.network.blacklist = patterns
        end

        # (see Vessel::Driver::Page#whitelist=)
        def whitelist=(patterns)
          page.network.whitelist = patterns
        end
      end
    end
  end
end
