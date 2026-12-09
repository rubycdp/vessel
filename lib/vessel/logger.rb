# frozen_string_literal: true

require "logger"
require "forwardable"

module Vessel
  class Logger
    class << self
      extend Forwardable

      delegate %i[debug info warn error] => :instance

      # @return [::Logger] the logger Vessel logs to
      attr_writer :instance

      # The logger Vessel logs to, by default to +$stderr+ at the info level.
      #
      # @return [::Logger]
      def instance
        @instance ||= ::Logger.new($stderr, level: :info)
      end
    end
  end
end
