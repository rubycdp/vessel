# frozen_string_literal: true

module Vessel
  # Helpers shared by the classes of Vessel.
  module Util
    module_function

    # Copies the nested hashes and arrays of a value, the other objects are shared.
    #
    # @param [Object] value
    #
    # @return [Object] the copy
    def deep_clone(value)
      case value
      when Hash
        value.inject({}) { |b, (k, v)| b.merge(k => deep_clone(v)) }
      when Array
        value.inject([]) { |b, v| b << deep_clone(v) }
      else
        value
      end
    end
  end
end
