# frozen_string_literal: true

module Vessel
  class Cargo
    # A field a handler declares, renamed and passed through its {FieldType}.
    class Field
      # @return [Symbol] the name, after +rename+
      attr_reader :name

      # @return [Object] the value
      attr_reader :value

      # @return [Proc, nil] the block called instead of +value+
      attr_reader :block

      # @return [Proc, nil] the field type block for the name
      attr_reader :typing

      # @param [Symbol, String] name
      # @param [Object] value
      # @param [Cargo] context
      #   The crawler the field type block is evaluated in.
      # @param [Hash{String => Symbol}, nil] rename
      #   Stores the field under another name.
      # @param [Boolean] typing
      #   Whether to pass the value through the field type.
      #
      # @yieldreturn [Object] the value, instead of +value+
      def initialize(name:, value:, context:, rename: nil, typing: true, &block)
        @name = rename(name, rename)
        @value = value
        @block = block
        @context = context
        @typing = FieldType.types[@name] if typing
      end

      # @return [Object] the value after the block and the field type
      def apply
        apply_block
        apply_typing
        value
      end

      private

      def apply_block
        return unless @block

        @value = @block.call
      end

      def apply_typing
        return unless typing

        @value = @context.instance_exec(value, &typing)
      end

      def rename(name, aliases)
        Hash(aliases).fetch(name.to_s, name).to_sym
      end
    end
  end
end
