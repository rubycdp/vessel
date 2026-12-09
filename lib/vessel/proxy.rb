# frozen_string_literal: true

module Vessel
  # A proxy rotation, the driver takes the next proxy for every page.
  class Proxy
    # @return [Array<Hash>, nil] the proxies, each with +host+, +port+, +user+ and +password+
    attr_reader :proxies

    # @return [Hash, nil] the next proxy, none when there are no proxies
    def next
      @index ||= 0
      @prepared ||= prepare
      return if proxies.nil? || proxies.empty?

      settings = proxies[@index % proxies.size]
      @index += 1
      settings
    end

    # Prepares the proxies before the first one is taken.
    #
    # @return [Boolean] true
    def prepare
      raise NotImplementedError
    end
  end

  # Takes the proxies of the +PROXIES+ constant in order.
  class RoundRobinProxy < Proxy
    # The proxies, redefined in a subclass.
    PROXIES = [].freeze

    def initialize
      @proxies = self.class::PROXIES
      super
    end

    # @return [Boolean] true
    def prepare
      true
    end
  end

  # Takes the proxies of the +PROXIES+ constant in an order shuffled once.
  class ShuffledProxy < RoundRobinProxy
    # Shuffles the proxies.
    #
    # @return [Boolean] true
    def prepare
      @proxies = @proxies.shuffle
      true
    end
  end
end
