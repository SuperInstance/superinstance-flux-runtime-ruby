# frozen_string_literal: true

require_relative '../flux_vm'

module Flux
  module Runtime
    # Runtime opcode registration module
    # Allows Ruby code to add custom FLUX opcodes dynamically
    class Opcode
      class << self
        attr_accessor :opcode_id, :format, :execute_block

        # Define a new opcode at runtime
        # @param opcode_id [Integer] 0-255 opcode number
        # @param format [Symbol] :A, :B, :C, :D, :E, or :G
        # @param block [Proc] execution block receiving vm and operands
        #
        # @example
        #   Flux::Runtime::Opcode.define(0xF0, format: :C) do |vm, rd, ra, rb|
        #     vm.gp[rd] = vm.gp[ra] + vm.gp[rb] * 2
        #   end
        def define(opcode_id, format: :C, &block)
          @opcode_id = opcode_id
          @format = format
          @execute_block = block

          # Register with VM
          FluxVM.register_opcode(self)
        end

        # Execute this opcode on a VM
        def execute(vm, *operands)
          @execute_block.call(vm, *operands)
        end

        # Create and register in one call
        def create(opcode_id, format: :C, &block)
          Class.new(self) do
            define(opcode_id, format: format, &block)
          end
        end
      end
    end

    # DSL for defining opcodes
    module OpcodeDSL
      def define_opcode(opcode_id, format: :C, &block)
        Opcode.define(opcode_id, format: format, &block)
      end
    end
  end
end

# Convenience: include in any class to get define_opcode method
module FluxRuntimeOpcodeDSL
  include Flux::Runtime::OpcodeDSL
end