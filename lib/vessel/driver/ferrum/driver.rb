# frozen_string_literal: true

require "ferrum"
require "vessel/driver/ferrum/page"

module Vessel
  class Driver
    # The +:ferrum+ driver, loads pages in Chrome.
    module Ferrum
      # Creates every page in a browser context of its own.
      class Driver < ::Vessel::Driver
        # The options passed to +Ferrum::Browser.new+ under the +driver+ ones.
        DEFAULT_OPTIONS = {
          timeout: 60,
          process_timeout: 30,
          browser_options: { "ignore-certificate-errors" => nil }
        }.freeze

        # (see Vessel::Driver.direct_network_errors)
        def self.direct_network_errors
          @direct_network_errors ||= (super + [::Ferrum::TimeoutError, ::Ferrum::StatusError]).freeze
        end

        driver_name :ferrum

        # (see Vessel::Driver#start)
        def start
          driver_options = settings.fetch(:driver_options, {})
          @browser = ::Ferrum::Browser.new(**DEFAULT_OPTIONS, **driver_options)
        end

        # (see Vessel::Driver#stop)
        def stop
          browser&.quit
          @browser = nil
        end

        # (see Vessel::Driver#create_page)
        def create_page(proxy: nil)
          page = browser.create_page(new_context: true, proxy: proxy)
          Page.new(page, context: browser.contexts[page.context_id])
        end
      end
    end
  end
end
