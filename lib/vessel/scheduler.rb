# frozen_string_literal: true

require "forwardable"
require "concurrent-ruby"

module Vessel
  # Visits the requests with the driver in a thread pool and queues the responses.
  class Scheduler
    extend Forwardable

    # @!method scheduled_task_count
    #   @return [Integer] the number of requests ever posted to the thread pool
    # @!method completed_task_count
    #   @return [Integer] the number of requests the thread pool finished
    # @!method queue_length
    #   @return [Integer] the number of requests waiting for a thread
    delegate %i[scheduled_task_count completed_task_count queue_length] => :pool

    # @return [Driver] the driver that visits the requests
    attr_reader :driver

    # @return [SizedQueue] the queue the results are pushed to
    attr_reader :queue

    # @return [Hash] the crawler's settings
    attr_reader :settings

    # @param [SizedQueue] queue
    #   Gets +[response, request, error]+ for every request.
    #
    # @param [Hash] settings
    #   The crawler's settings.
    def initialize(queue, settings)
      @queue = queue
      @settings = settings
      @driver = Driver::Registry.instance.build(settings)
      @draining = Concurrent::AtomicBoolean.new
    end

    # Visits the requests in the thread pool and pushes the results to the queue.
    #
    # @param [Array<Request>] requests
    #
    # @return [Array<Concurrent::Future>]
    def post(*requests)
      requests.flatten.map do |request|
        Concurrent::Future.execute(executor: pool,
                                   args: [request]) { |r| queue << visit(r) }
      end
    end

    # Skips the requests that haven't started yet, they're pushed to the queue as
    # rejected responses so the engine can tell when the run is done.
    #
    # @return [void]
    def drain
      @draining.make_true
    end

    # Waits up to 30 seconds for the thread pool to finish and stops the driver.
    #
    # @return [void]
    def stop
      pool.shutdown
      pool.kill unless pool.wait_for_termination(30)
      driver.stop
    end

    # Kills the thread pool and stops the driver.
    #
    # @return [void]
    def force_kill
      pool.send(:ns_kill_execution)
      driver.stop
    end

    # @return [Boolean] whether no request is queued or in progress
    def idle?
      queue_length.zero? && scheduled_task_count == completed_task_count
    end

    private

    def visit(request)
      return driver.go_to(request) unless @draining.true?

      response = Response.new(**request.to_handler)
      response.rejected = true
      [response, request]
    end

    def pool
      @pool ||= Concurrent::ThreadPoolExecutor.new(
        max_queue: 0,
        min_threads: settings[:min_threads],
        max_threads: settings[:max_threads]
      )
    end
  end
end
