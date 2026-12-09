# frozen_string_literal: true

require "vessel/engine/stats"

module Vessel
  # Runs a crawler: schedules its requests, calls its handlers with the responses and
  # passes the items through the middleware.
  class Engine
    include Stats

    # The signals that stop a run gracefully, a second one stops it at once.
    SIGNALS = %w[INT TERM].freeze

    # Builds an engine and runs the crawl.
    #
    # @param (see #initialize)
    #
    # @return [Engine] the engine after the run ended
    def self.run(...)
      new(...).tap(&:run)
    end

    # @return [Class<Cargo>] the crawler being run
    attr_reader :crawler_class

    # @return [Hash] the settings of the run, a copy of the crawler's ones
    attr_reader :settings

    # @return [Scheduler] the scheduler that visits the requests
    attr_reader :scheduler

    # @return [MiddlewareScheduler] the scheduler that passes the items through the middleware
    attr_reader :middleware_scheduler

    # @param [Class<Cargo>] klass
    #   The crawler to run.
    #
    # @param [Hash, nil] overrides
    #   Merged on top of a copy of the crawler's settings for this run.
    #
    # @yield [item] Used instead of the crawler's middleware when given.
    # @yieldparam [Hash] item
    def initialize(klass, overrides = nil, &)
      @crawler_class = klass
      @settings = Util.deep_clone(klass.settings).merge(Hash(overrides))
      @queue = SizedQueue.new(settings[:max_threads])
      @scheduler = Scheduler.new(@queue, settings)
      @middleware_scheduler = MiddlewareScheduler.new(settings, &)
      @stopping = Concurrent::AtomicBoolean.new
    end

    # Runs the crawl until no requests and no items are left, or until it's stopped.
    # The first SIGINT or SIGTERM calls {#stop}, the second one {#kill}, and the
    # previous signal handlers are restored when the run ends. The logger is set to
    # the +log_level+ setting or +VESSEL_LOG_LEVEL+ during the run.
    #
    # @return [void]
    def run
      within_run do
        new_crawler.before_start
        new_crawler.before(stats)
        @info_task = Concurrent::TimerTask.execute(execution_interval: crawler_class::INFO_INTERVAL) do
          new_crawler.info(stats)
        end
        schedule(crawler_class.start_requests(settings))
        event_loop
      ensure
        @info_task&.shutdown
        shutdown
        new_crawler.after(stats)
        new_crawler.info(stats)
        new_crawler.before_stop
      end
    end

    # Visits one url and calls the handler with its response, without the run
    # callbacks.
    #
    # @param [String] url
    # @param [Symbol, String] handler
    # @param [Hash, nil] data
    #
    # @return [void]
    def parse(url, handler, data = nil)
      within_run do
        request = crawler_class.build_request(url: url, handler: handler, data: data, settings: settings)
        schedule(request)
        event_loop
      ensure
        shutdown
      end
    end

    # Stops the run gracefully: nothing new is scheduled, the requests already
    # scheduled are skipped, the pages that are loading and the items in the
    # pipeline are finished, and the run ends with the usual callbacks.
    #
    # @return [void]
    def stop
      return unless @stopping.make_true

      Logger.info("Engine: stopping after the requests in progress, press Ctrl+C again to force it")
      scheduler.drain
      @queue.close if idle?
    end

    # Stops the run at once, the pages that are loading and the items in the
    # pipeline are dropped.
    #
    # @return [void]
    def kill
      Logger.info("Engine: forcing to stop")
      @stopping.make_true
      @queue.clear
      @queue.close
      scheduler.force_kill
      middleware_scheduler.force_kill
    end

    # @return [Boolean] whether {#stop} or {#kill} was called
    def stopping?
      @stopping.true?
    end

    # Calls the crawler's handler with a response and schedules or processes what
    # it yields. The error the request failed with, or the one the handler raised,
    # is passed to the crawler's +on_error+ instead, and an error raised there
    # aborts the run.
    #
    # @param [Response] response
    # @param [Request] request
    # @param [StandardError, nil] error
    #
    # @raise [StandardError] the error +on_error+ raised
    #
    # @return [void]
    def handle(response, request, error)
      increase(:res_dequeued)
      return if response.rejected

      crawler = new_crawler(response)
      store_cookies(response.cookies) if settings[:allow_cookies]
      error ? recover(crawler, request, error) : call_handler(crawler, request)
    ensure
      increase(:res_handled)
      response.close
    end

    private

    def engine_idle?
      @queue.empty? &&
        req_enqueued.value == res_dequeued.value &&
        res_dequeued.value == res_handled.value &&
        item_pipelined.value == item_processed.value &&
        item_processed.value == (item_sent.value + item_rejected.value)
    end

    def engine_and_scheduler_idle?
      engine_idle? && @scheduler.idle?
    end

    def idle?
      engine_and_scheduler_idle? && middleware_scheduler.idle?
    end

    def schedule(*requests)
      return if stopping?

      requests.flatten.size.times { increase(:req_enqueued) }
      scheduler.post(*requests)
    end

    def shutdown
      scheduler.stop
      middleware_scheduler.stop
    end

    def store_cookies(cookies)
      settings[:cookies] = (Array(cookies) + Array(settings[:cookies])).uniq { |c| c.values_at(:name, :domain, :path) }
    end

    def new_crawler(response = nil)
      crawler_class.new(response, settings: settings)
    end

    def call_handler(crawler, request)
      Logger.debug("Engine: crawler starts processing #{request.url} with :#{request.handler}")
      crawler.send(*[request.handler].compact) { |*r| dispatch(r, request.handler) }
      Logger.debug("Engine: crawler stopped processing #{request.url}")
    rescue StandardError => e
      recover(crawler, request, e)
    end

    def recover(crawler, request, error)
      increase(:errors)
      crawler.on_error(request, error) { |*r| dispatch(r, :on_error) }
    end

    def dispatch(result, handler)
      result = result.flatten
      if result.all?(Request)
        Logger.debug("Engine: :#{handler} enqueued requests #{result.map { |r| r.url.to_s }}")
        schedule(result)
      else
        result.each { |f| process(f) }
      end
    end

    def process(fields)
      increase(:item_pipelined)
      middleware_scheduler&.call(fields)&.add_observer(self, :on_item_processed)
    end

    def on_item_processed(_time, _value, error)
      increase(:item_processed)
      increase(:item_sent) unless error
      increase(:item_rejected) if error

      if error && !error.is_a?(Middleware::InvalidItemError)
        Logger.error("Engine: issue `#{error.class}: #{error.message}` raised in the middleware")
        Logger.error("Engine: \n#{error.backtrace.join("\n")}")
      end

      @queue.close if engine_and_scheduler_idle? && middleware_scheduler.idle?(after: true)
    end

    def within_run(&)
      with_signal_traps { with_log_level(&) }
    end

    def with_log_level
      level = ENV.fetch("VESSEL_LOG_LEVEL", settings[:log_level])
      return yield unless level

      previous = Logger.instance.level
      Logger.instance.level = level
      yield
    ensure
      Logger.instance.level = previous if previous
    end

    def with_signal_traps
      previous = SIGNALS.to_h { |s| [s, trap(s) { Thread.new { stopping? ? kill : stop } }] }
      yield
    ensure
      previous&.each { |s, h| trap(s, h || "DEFAULT") }
    end

    def event_loop
      until @queue.closed?
        message = @queue.pop
        break unless message

        response, request, error = message
        handle(response, request, error)
        @queue.close if idle?
      end
    rescue StandardError => e
      Logger.error("Engine: aborting the run on `#{e.class}: #{e.message}`")
      kill
      raise
    end
  end
end
