# frozen_string_literal: true

module Flux
  class FluxRuntimeError < StandardError
    attr_reader :opcode, :pc

    def initialize(message, opcode: nil, pc: nil)
      super(message)
      @opcode = opcode
      @pc = pc
    end
  end

  class HaltError < FluxRuntimeError
    def initialize(pc = nil)
      super('VM halted', opcode: :Halt, pc: pc)
    end
  end

  class PanicError < FluxRuntimeError
    def initialize(message = 'VM panicked', pc: nil, opcode: nil)
      super(message, opcode: opcode || :Panic, pc: pc)
    end
  end

  class YieldError < FluxRuntimeError
    def initialize(pc = nil)
      super('VM yielded', opcode: :Yield, pc: pc)
    end
  end

  class UnknownOpcodeError < FluxRuntimeError
    def initialize(opcode, pc = nil)
      super("Unknown opcode: 0x#{opcode.to_s(16).upcase}", opcode: opcode, pc: pc)
    end
  end

  class DivideByZeroError < FluxRuntimeError
    def initialize(pc = nil)
      super('Divide by zero', opcode: :IDiv, pc: pc)
    end
  end

  class MemoryAccessError < FluxRuntimeError
    def initialize(address, pc = nil)
      super("Memory access error at address 0x#{address.to_s(16)}", pc: pc)
    end
  end
end