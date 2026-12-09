# frozen_string_literal: true

require "concurrent"
require "forwardable"

module Vessel
  # Passes the items through the middleware in a thread pool.
  class MiddlewareScheduler
    extend Forwardable

    delegate %i[scheduled_task_count completed_task_count queue_length] => :pool

    # @return [Hash] the settings of the run
    attr_reader :settings

    # @return [Array<Middleware, Proc>] the pipeline, the block of +run+ when given
    attr_reader :middlewares

    # @param [Hash] settings
    #   The settings of the run.
    #
    # @yield [hash, fields] Used instead of the +middleware+ setting when given.
    def initialize(settings, &block)
      @settings = settings
      @middlewares = if block_given?
                       [block]
                     else
                       settings[:middleware].map { |m| Object.const_get(m).new(settings) }
                     end
    end

    # @param [Cargo::Fields, Hash] fields
    #   The item a handler yielded.
    #
    # @return [Concurrent::Future] the item after the last middleware
    def call(fields)
      Concurrent::Future.execute(executor: pool) do
        middlewares.inject(fields.to_h) { |hash, middleware| middleware.call(hash, fields) }
      end
    end

    # @return [Concurrent::ThreadPoolExecutor] the thread pool the items are processed in
    def pool
      @pool ||= Concurrent::ThreadPoolExecutor.new(
        min_threads: settings[:min_threads],
        max_threads: settings[:max_threads],
        max_queue: 0
      )
    end

    # @param [Boolean] after
    #   Whether it's called by the task that just finished.
    #
    # @return [Boolean] whether no item is being processed or waits to be
    def idle?(after: false)
      completed_tasks = completed_task_count + (after ? 1 : 0)
      queue_length.zero? && scheduled_task_count == completed_tasks
    end

    # Waits up to 30 seconds for the items being processed and stops the thread pool.
    #
    # @return [void]
    def stop
      pool.shutdown
      pool.kill unless pool.wait_for_termination(30)
    end

    # Kills the thread pool.
    #
    # @return [void]
    def force_kill
      pool.send(:ns_kill_execution)
    end
  end
end
