# frozen_string_literal: true

module Vessel
  class Cargo
    # Normalizes the values of the fields by their names.
    class FieldType
      class << self
        # Registers a block every field with one of the names is passed through.
        #
        # @param [Array<Symbol, String>] names
        #
        # @yieldparam [Object] value
        # @yieldreturn [Object] the normalized value
        #
        # @return [void]
        def add(*names, &block)
          names.each { |n| types.merge!(n.to_sym => block) }
        end

        # @return [Hash{Symbol => Proc}] the blocks by field name
        def types
          @types ||= {}
        end
      end
    end
  end
end
