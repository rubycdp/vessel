# frozen_string_literal: true

module Vessel
  class Cargo
    # The fields a handler declared, yielded as an item.
    class Fields
      # @return [Hash{Symbol => Object}] the service fields, kept out of the item
      attr_reader :service

      # @param [Hash, nil] data
      def initialize(data = nil)
        @service = {}
        @fields = data.to_h
      end

      # @param [Symbol, String] key
      # @param [Object] value
      #
      # @return [Object] the value
      def []=(key, value)
        @fields[key.to_sym] = value
      end

      # @param [Symbol, String] key
      #
      # @return [Object, nil] the value
      def [](key)
        @fields[key.to_sym]
      end

      # @param [Array<Symbol>] args
      #
      # @return [Array] the values of the keys
      def values_at(*args)
        @fields.values_at(*args)
      end

      # @return [Integer] the number of fields
      def count
        @fields.count
      end

      # @yieldparam [Symbol] key
      # @yieldparam [Object] value
      #
      # @return [Hash] the fields the block returns true for
      def select(&)
        @fields.send(:select, &)
      end

      # @param [Array] value
      #
      # @return [Array] the fields zipped with the values
      def zip(value)
        @fields.zip(value)
      end

      # @param [Symbol] value
      #
      # @return [Boolean] whether a field has the name
      def key?(value)
        @fields.key?(value)
      end

      # @return [Array<Symbol>] the names of the fields
      def keys
        @fields.keys
      end

      # @return [Hash{Symbol => Object}] the fields
      def to_h
        @fields
      end

      # @yieldparam [Symbol] key
      # @yieldparam [Object] value
      #
      # @return [Hash] the fields
      def each(&)
        @fields.each(&)
      end
    end
  end
end
