# frozen_string_literal: true

require "vessel/cargo/field"
require "vessel/cargo/field_type"
require "vessel/cargo/fields"

module Vessel
  class Cargo
    # The instance methods to declare fields in a handler.
    module Fieldable
      # @return [Fields] the fields declared so far
      def fields
        @fields ||= Fields.new
      end

      # Declares a field.
      #
      # @param [Symbol, String] name
      # @param [Hash] rest
      #   +:value+, +:service+ to keep the field out of the item, +:rename+ and +:typing+,
      #   see {Field#initialize}.
      #
      # @yieldreturn [Object] the value, instead of +:value+
      #
      # @return [Object] the value stored
      def field(name, *rest, &)
        options = rest.last.is_a?(Hash) ? rest.pop : {}
        service = options.delete(:service)
        field = Field.new(name: name, value: options[:value], context: self, **options, &)
        value = field.apply
        if service
          fields.service[name.to_sym] = value
        else
          fields[field.name] = value
        end
      end
    end
  end
end
