# frozen_string_literal: true

require "forwardable"

module Vessel
  class Driver
    module Mechanize
      # A Mechanize agent and the page it loaded.
      class Page < Page
        extend Forwardable

        delegate %i[css at_css xpath at_xpath body] => :page

        # @return [::Mechanize] the agent
        attr_reader :mechanize

        # @param [::Mechanize] mechanize
        def initialize(mechanize)
          super()
          @mechanize = mechanize
        end

        # (see Vessel::Driver::Page#close)
        def close
          mechanize.shutdown
          @mechanize = nil
        end

        # (see Vessel::Driver::Page#go_to)
        def go_to(url)
          mechanize.get(url)
        end

        # (see Vessel::Driver::Page#headers=)
        def headers=(headers)
          mechanize.request_headers = headers
        end

        # (see Vessel::Driver::Page#headers)
        def headers
          mechanize.request_headers
        end

        # (see Vessel::Driver::Page#cookies=)
        def cookies=(cookies)
          cookies.each { |c| mechanize.cookie_jar << ::Mechanize::Cookie.new(c) }
        end

        # (see Vessel::Driver::Page#cookies)
        def cookies
          mechanize.cookies
        end

        # (see Vessel::Driver::Page#status)
        def status
          page.code.to_i
        end

        # (see Vessel::Driver::Page#size)
        def size
          page.content.bytesize
        end

        # (see Vessel::Driver::Page#current_url)
        def current_url
          page&.uri.to_s
        end

        # rubocop:disable all

        # (see Vessel::Driver::Page#blacklist=)
        def blacklist=(patterns)
          @@_blacklist_warning ||= begin
            warn "blacklist is not supported by mechanize driver"
            true
          end
        end

        # (see Vessel::Driver::Page#whitelist=)
        def whitelist=(patterns)
          @@_whitelist_warning ||= begin
            warn "whitelist is not supported by mechanize driver"
            true
          end
        end
        # rubocop:enable all

        # (see Vessel::Driver::Page#page)
        def page
          mechanize.current_page
        end
      end
    end
  end
end
