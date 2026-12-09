# frozen_string_literal: true

module Vessel
  # A step of the item pipeline, declared by class name with the +middleware+ setting.
  class Middleware
    # Raised by a middleware to reject an item without logging an error.
    class InvalidItemError < RuntimeError; end

    # @return [Hash] the crawler's settings
    attr_reader :settings

    # @param [Hash] settings
    #   The crawler's settings.
    def initialize(settings)
      @settings = settings
    end

    # Processes an item.
    #
    # @param [Hash] hash
    #   The item as the previous middleware returned it, the yielded item as a hash
    #   for the first one.
    # @param [Cargo::Fields, Hash] fields
    #   The item the handler yielded.
    #
    # @raise [InvalidItemError] to reject the item, any other error rejects it too and is logged
    #
    # @return [Hash] the item for the next middleware
    def call(hash, fields)
      raise NotImplementedError
    end

    # @param [Middleware] other
    #
    # @return [Boolean] whether both are instances of the same class
    def ==(other)
      self.class == other.class
    end
  end
end
