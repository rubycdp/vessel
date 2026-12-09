# frozen_string_literal: true

module Vessel
  class Cargo
    module Callbacks
      INFO_INTERVAL = 4

      # Called before anything is scheduled.
      #
      # @return [void]
      def before_start; end

      # Called with the initial stats.
      #
      # @param [Hash{Symbol => Integer, Boolean}] _stats
      #
      # @return [void]
      def before(_stats); end

      # Called on every stats counter change.
      #
      # @param [Symbol] _counter
      #   The name of the counter that changed.
      #
      # @param [Hash{Symbol => Integer, Boolean}] _stats
      #
      # @return [void]
      def after_change(_counter, _stats); end

      # Called every {INFO_INTERVAL} seconds and when the run ends, logs the stats.
      #
      # @param [Hash{Symbol => Integer, Boolean}] stats
      #
      # @return [void]
      def info(stats)
        Vessel::Logger.info "Cargo: #{stats.map { |k, v| "#{k}=#{v}" }.join(', ')}"
      end

      # Called when the engine is done.
      #
      # @param [Hash{Symbol => Integer, Boolean}] _stats
      #
      # @return [void]
      def after(_stats); end

      # Called last, when the run ends.
      #
      # @return [void]
      def before_stop; end

      # Called when a request failed after all the attempts or its handler raised,
      # logs the error and the run goes on. Raise to abort the run, the error is
      # then re-raised by {Cargo.run}.
      #
      # @param [Request] request
      #
      # @param [StandardError] error
      #
      # @yield [*results] Requests to schedule or items to process, as in a handler.
      #
      # @return [void]
      def on_error(request, error)
        Vessel::Logger.error("Cargo: #{request.url} failed with `#{error.class}: #{error.message}`\n" \
                             "#{Array(error.backtrace).join("\n")}")
      end
    end
  end
end
