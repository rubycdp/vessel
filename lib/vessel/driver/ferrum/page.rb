# frozen_string_literal: true

require "forwardable"

module Vessel
  class Driver
    module Ferrum
      class Page < Page
        extend Forwardable

        delegate %i[css at_css xpath at_xpath go_to] => :page

        attr_reader :page

        def initialize(page, context:)
          super()
          @page = page
          @context = context
        end

        def close
          @context.dispose if page.use_proxy?
          page.close
        end

        def headers=(headers)
          return unless headers

          page.headers.set(headers)
        end

        def headers
          page.headers.get
        end

        def cookies=(cookies)
          cookies.each { |c| page.cookies.set(c) }
        end

        def cookies
          page.cookies.to_a
        end

        def body
          page.html
        end

        def current_url
          page.url
        end

        def status
          page.network.status
        end

        def size
          page.network.traffic.map do |req|
            [req.response&.body_size, req.response&.headers_size]
          end.flatten.compact.inject(&:+)
        end

        def blacklist=(patterns)
          page.network.blacklist = patterns
        end

        def whitelist=(patterns)
          page.network.whitelist = patterns
        end
      end
    end
  end
end
