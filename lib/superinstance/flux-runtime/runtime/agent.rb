# frozen_string_literal: true

require_relative '../flux_vm'

module Flux
  module Runtime
    # Agent shell that wraps a FluxVM and provides method_missing
    # for PLATO-based capability lookup
    #
    # @example
    #   agent = Flux::Runtime::Agent.new
    #   agent.load(bytecode)
    #   agent.run
    #
    # @example with PLATO
    #   client = PLATO::Client.new
    #   agent = Flux::Runtime::Agent.new(plato_client: client, vessel_id: 'my-agent')
    #
    #   # Unknown method triggers PLATO lookup
    #   result = agent.learned_capability(arg1, arg2)
    #
    class Agent
      attr_reader :vm, :vessel_id

      def initialize(plato_client: nil, vessel_id: nil)
        @vm = FluxVM.new
        @plato = plato_client
        @vessel_id = vessel_id
        @capabilities = {}
      end

      # Load bytecode into the VM
      def load(bytecode)
        @vm.load(bytecode)
        self
      end

      # Run the VM
      def run(max_cycles: nil)
        @vm.run(max_cycles: max_cycles)
        self
      end

      # Step one instruction
      def step
        @vm.step
        self
      end

      # Reset the VM
      def reset
        @vm.reset
        self
      end

      # Get current state
      def state
        @vm.state
      end

      # Get register values
      def regs
        @vm.regs
      end

      # Get execution stats
      def stats
        @vm.stats
      end

      # Delegate unknown methods to VM if they exist there
      # Otherwise, look up in PLATO
      def method_missing(method_name, *args, &block)
        # Check if it's a VM method
        if @vm.respond_to?(method_name)
          @vm.send(method_name, *args, &block)
        else
          # Look up capability in PLATO
          capability = lookup_capability(method_name)

          if capability
            execute_capability(capability, *args, &block)
          else
            super
          end
        end
      end

      # Proper introspection support
      def respond_to_missing?(method_name, include_private = false)
        @vm.respond_to?(method_name, include_private) ||
          lookup_capability(method_name) ||
          super
      end

      private

      # Look up a capability by name in PLATO
      def lookup_capability(capability_name)
        return nil unless @plato && @vessel_id

        @capabilities[capability_name] ||= @plato.query_tiles(
          "capabilities:#{@vessel_id}",
          capability_name.to_s
        ).first
      end

      # Execute a capability from PLATO
      def execute_capability(capability, *args, &block)
        # Capability is a PLATO tile containing:
        # - opcode: the FLUX opcode to execute
        # - handler: Ruby code to run
        if capability.is_a?(Hash)
          if capability[:handler]
            instance_exec(*args, capability[:handler], &capability[:handler])
          elsif capability[:opcode]
            @vm.send("op#{capability[:opcode]}", *args)
          else
            raise ArgumentError, 'Capability must have :handler or :opcode'
          end
        else
          # Assume it's executable
          capability.call(*args)
        end
      end
    end
  end
end