# frozen_string_literal: true

require "mechanize"
require "vessel/driver/mechanize/page"

module Vessel
  class Driver
    # The +:mechanize+ driver, makes plain HTTP requests.
    module Mechanize
      # Creates a Mechanize agent for every page.
      class Driver < ::Vessel::Driver
        # (see Vessel::Driver.direct_network_errors)
        def self.direct_network_errors
          @direct_network_errors ||= (super + [::Net::HTTP::Persistent::Error]).freeze
        end

        # (see Vessel::Driver.indirect_network_errors)
        def self.indirect_network_errors
          @indirect_network_errors ||= (super + [::Mechanize::ResponseCodeError]).freeze
        end

        driver_name :mechanize

        # (see Vessel::Driver#start)
        def start
          # Nothing to start here
        end

        # (see Vessel::Driver#stop)
        def stop
          # Nothing to stop here
        end

        # (see Vessel::Driver#create_page)
        def create_page(proxy: nil)
          mechanize = ::Mechanize.new do |m|
            m.user_agent = settings.dig(:headers, "User-Agent")
            m.set_proxy(proxy[:host], proxy[:port], proxy[:user], proxy[:password]) if proxy
          end

          Page.new(mechanize)
        end
      end
    end
  end
end
