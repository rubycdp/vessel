# frozen_string_literal: true

require "logger"
require "forwardable"

module Vessel
  # Where Vessel logs to, see {Vessel.logger=} to replace it.
  class Logger
    class << self
      extend Forwardable

      delegate %i[debug info warn error] => :instance

      # @return [::Logger] the logger Vessel logs to
      attr_writer :instance

      # The logger Vessel logs to, by default to +$stderr+ at the level from the
      # +VESSEL_LOG_LEVEL+ environment variable or at the info level.
      #
      # @return [::Logger]
      def instance
        @instance ||= ::Logger.new($stderr, level: ENV.fetch("VESSEL_LOG_LEVEL", "info"))
      end
    end
  end
end
