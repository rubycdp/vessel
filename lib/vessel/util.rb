# frozen_string_literal: true

require "concurrent/set"

module Vessel
  module Util
    LIB_DIR = File.join(File.expand_path("..", __dir__), "")
    WARNED_DEPRECATIONS = Concurrent::Set.new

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

    # Warns that a name is deprecated, once for every place outside of Vessel that uses it.
    #
    # @param [String] name
    #   The deprecated name.
    # @param [String] replacement
    #   The name to use instead.
    #
    # @return [void]
    def deprecate(name, replacement)
      location = caller_locations.find { |l| !l.path.start_with?(LIB_DIR) } || caller_locations(2, 1).first
      return unless WARNED_DEPRECATIONS.add?([name, location.to_s])

      warn("#{location.path}:#{location.lineno}: warning: Vessel: `#{name}` is deprecated " \
           "and will be removed in 1.0, use `#{replacement}` instead")
    end
  end
end
