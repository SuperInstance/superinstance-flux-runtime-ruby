# frozen_string_literal: true

$LOAD_PATH.unshift File.expand_path('lib', __dir__)
require 'superinstance/flux-runtime'

RSpec.describe Flux::FluxVM do
  let(:vm) { Flux::FluxVM.new }

  describe 'basic arithmetic' do
    it 'performs IAdd: set R9=2, R10=3, IAdd R8,R9,R10 -> R8=5' do
      # IAdd opcode (0x21) + Rd=8, Ra=9, Rb=10
      bytecode = [0x21, 8, 9, 10].pack('C*')
      vm.load(bytecode)

      # Set R9=2, R10=3 using IInc (0x28)
      bytecode_set = [
        0x28, 9, 2, 0,  # IInc R9, 2
        0x28, 10, 3, 0  # IInc R10, 3
      ].pack('C*')

      vm2 = Flux::FluxVM.new
      # Use Load32/Store32 for memory setup
      vm2.gp[9] = 2
      vm2.gp[10] = 3

      # Now run IAdd R8,R9,R10
      vm2.load([0x21, 8, 9, 10].pack('C*'))
      vm2.step

      expect(vm2.gp[8]).to eq(5)
    end

    it 'performs IMul: R9=7, R10=3, IMul R8,R9,R10 -> R8=21' do
      vm.gp[9] = 7
      vm.gp[10] = 3

      # IMul opcode (0x23) + Rd=8, Ra=9, Rb=10
      bytecode = [0x23, 8, 9, 10].pack('C*')
      vm.load(bytecode)
      vm.step

      expect(vm.gp[8]).to eq(21)
    end

    it 'compares: ICmpGt 10>3 -> 1' do
      vm.gp[9] = 10
      vm.gp[10] = 3

      # ICmpGt opcode (0x36) + Rd=8, Ra=9, Rb=10
      bytecode = [0x36, 8, 9, 10].pack('C*')
      vm.load(bytecode)
      vm.step

      expect(vm.gp[8]).to eq(1)
    end

    it 'compares: ICmpGt 3>10 -> 0' do
      vm.gp[9] = 3
      vm.gp[10] = 10

      bytecode = [0x36, 8, 9, 10].pack('C*')
      vm.load(bytecode)
      vm.step

      expect(vm.gp[8]).to eq(0)
    end

    it 'performs IDiv: 20/4 -> 5' do
      vm.gp[9] = 20
      vm.gp[10] = 4

      # IDiv opcode (0x24) + Rd=8, Ra=9, Rb=10
      bytecode = [0x24, 8, 9, 10].pack('C*')
      vm.load(bytecode)
      vm.step

      expect(vm.gp[8]).to eq(5)
    end

    it 'negates: INeg on 5 -> -5' do
      vm.gp[9] = 5

      # INeg opcode (0x26) + Rd=8, Ra=9, Rb=0 (ignored)
      bytecode = [0x26, 8, 9, 0].pack('C*')
      vm.load(bytecode)
      vm.step

      expect(vm.gp[8]).to eq(-5)
    end
  end

  describe 'halt' do
    it 'stops VM on Halt instruction' do
      # Halt opcode (0x00) alone
      bytecode = [0x00].pack('C*')
      vm.load(bytecode)
      vm.step

      expect(vm.state).to eq(:halted)
    end

    it 'run loop stops on Halt' do
      bytecode = [0x00].pack('C*')
      vm.load(bytecode)
      vm.run

      expect(vm.state).to eq(:halted)
    end
  end

  describe 'memory operations' do
    it 'performs StackAlloc + Store32 + Load32' do
      # Allocate stack space
      vm.gp[Flux::FluxVM::SP_REG] = vm.instance_variable_get(:memory_size)

      # StackAlloc R8, 16 (allocate 16 bytes, store new SP in R8)
      bytecode = [0x79, 8, 16, 0].pack('C*')
      vm.load(bytecode)
      vm.step

      sp_after = vm.gp[Flux::FluxVM::SP_REG]
      expect(vm.gp[8]).to eq(sp_after)

      # Store value 42 at the allocated stack
      base = vm.gp[8]
      vm.gp[9] = 42

      # Use LoadAddr to get address
      vm2 = Flux::FluxVM.new
      vm2.gp[Flux::FluxVM::SP_REG] = vm2.instance_variable_get(:memory_size)

      # StackAlloc R8, 4
      vm2.load([0x79, 8, 4, 0].pack('C*'))
      vm2.step

      addr = vm2.gp[8]
      vm2.gp[9] = 42

      # Store32 R9, R8, 0 (store 42 at [R8+0])
      vm2.load([0x76, 9, 8, 0, 0].pack('C*'))
      vm2.step

      # Load32 R10, R8, 0 (load from [R8+0] into R10)
      vm2.load([0x72, 10, 8, 0, 0].pack('C*'))
      vm2.step

      expect(vm2.gp[10]).to eq(42)
    end
  end

  describe 'register operations' do
    it 'performs IMov (register copy)' do
      vm.gp[9] = 100

      # IMov opcode (0x20) + Rd=8, Rs=9
      bytecode = [0x20, 8, 9].pack('C*')
      vm.load(bytecode)
      vm.step

      expect(vm.gp[8]).to eq(100)
    end

    it 'performs Dup (duplicate register)' do
      vm.gp[9] = 55

      # Dup opcode (0x12) + Rd=8, Rs=9
      bytecode = [0x12, 8, 9].pack('C*')
      vm.load(bytecode)
      vm.step

      expect(vm.gp[8]).to eq(55)
    end

    it 'performs Swap (swap registers)' do
      vm.gp[9] = 10
      vm.gp[10] = 20

      # Swap opcode (0x13) + Ra=9, Rb=10
      bytecode = [0x13, 9, 10].pack('C*')
      vm.load(bytecode)
      vm.step

      expect(vm.gp[9]).to eq(20)
      expect(vm.gp[10]).to eq(10)
    end
  end

  describe 'state management' do
    it 'resets VM state' do
      vm.gp[8] = 123
      vm.step  # trigger something

      vm.reset

      expect(vm.gp[8]).to eq(0)
      expect(vm.pc).to eq(0)
      expect(vm.state).to eq(:running)
    end

    it 'returns correct stats' do
      vm.gp[9] = 1
      vm.gp[10] = 2

      bytecode = [0x21, 8, 9, 10].pack('C*')
      vm.load(bytecode)
      vm.step

      stats = vm.stats
      expect(stats[:cycles]).to eq(1)
      expect(stats[:instruction_count]).to eq(1)
    end
  end

  describe 'flags' do
    it 'sets Z flag on zero result' do
      vm.gp[9] = 0
      vm.gp[10] = 0

      bytecode = [0x21, 8, 9, 10].pack('C*')  # R8 = R9 + R10 = 0
      vm.load(bytecode)
      vm.step

      expect(vm.flags & Flux::FluxVM::FLAG_Z).not_to eq(0)
    end

    it 'sets S flag on negative result' do
      vm.gp[9] = -5
      vm.gp[10] = 1

      bytecode = [0x22, 8, 9, 10].pack('C*')  # R8 = R9 - R10 = -6
      vm.load(bytecode)
      vm.step

      expect(vm.flags & Flux::FluxVM::FLAG_S).not_to eq(0)
    end
  end

  describe 'error handling' do
    it 'raises on unknown opcode' do
      bytecode = [0xFF].pack('C*')  # Invalid opcode
      vm.load(bytecode)

      expect { vm.step }.to raise_error(Flux::UnknownOpcodeError)
    end

    it 'raises on divide by zero' do
      vm.gp[9] = 10
      vm.gp[10] = 0

      bytecode = [0x24, 8, 9, 10].pack('C*')
      vm.load(bytecode)

      expect { vm.step }.to raise_error(Flux::DivideByZeroError)
    end
  end
end

RSpec.describe Flux::Assembler do
  let(:asm) { Flux::Assembler.new }

  describe 'assembly' do
    it 'assembles HALT instruction' do
      bytecode = asm.assemble('HALT')
      expect(bytecode.getbyte(0)).to eq(0x00)
    end

    it 'assembles IADD with registers' do
      bytecode = asm.assemble('IADD R8, R9, R10')
      expect(bytecode.getbyte(0)).to eq(0x21)
      expect(bytecode.getbyte(1)).to eq(8)
      expect(bytecode.getbyte(2)).to eq(9)
      expect(bytecode.getbyte(3)).to eq(10)
    end

    it 'assembles IINC with immediate' do
      bytecode = asm.assemble('IINC R8, 42')
      expect(bytecode.getbyte(0)).to eq(0x28)
      expect(bytecode.getbyte(1)).to eq(8)
      expect(bytecode.getbyte(2)).to eq(42)  # imm16 lo
      expect(bytecode.getbyte(3)).to eq(0)    # imm16 hi
    end

    it 'handles register aliases' do
      bytecode = asm.assemble('IADD RV, A0, A1')
      expect(bytecode.getbyte(1)).to eq(8)   # RV
      expect(bytecode.getbyte(2)).to eq(9)   # A0
      expect(bytecode.getbyte(3)).to eq(10)  # A1
    end

    it 'handles hex immediates' do
      bytecode = asm.assemble('IINC R8, 0x2A')
      expect(bytecode.getbyte(2)).to eq(0x2A)
    end

    it 'ignores comments' do
      bytecode = asm.assemble(<<~ASM)
        # This is a comment
        HALT  // Another comment
      ASM
      expect(bytecode.getbyte(0)).to eq(0x00)
    end
  end
end

RSpec.describe Flux::Disassembler do
  let(:dis) { Flux::Disassembler.new }

  describe 'disassembly' do
    it 'disassembles HALT' do
      bytecode = [0x00].pack('C*')
      output = dis.disassemble(bytecode)
      expect(output).to include('Halt')
    end

    it 'disassembles IADD' do
      bytecode = [0x21, 8, 9, 10].pack('C*')
      output = dis.disassemble(bytecode)
      expect(output).to include('IAdd')
      expect(output).to include('R8')
      expect(output).to include('R9')
      expect(output).to include('R10')
    end
  end
end

RSpec.describe Flux::Loader do
  let(:loader) { Flux::Loader.new }

  describe 'loading' do
    it 'loads raw bytecode without header' do
      bytecode = [0x00, 0x01, 0x02].pack('C*')
      Tempfile.create(['test', '.flux']) do |f|
        f.binwrite(bytecode)
        f.close

        loaded = loader.load_file(f.path)
        expect(loaded).to eq(bytecode)
      end
    end

    it 'strips FLUX header' do
      header = 'FLUX'.b + [1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0].pack('C*')
      bytecode = [0x00, 0x01, 0x02].pack('C*')
      full = header + bytecode

      Tempfile.create(['test', '.flux']) do |f|
        f.binwrite(full)
        f.close

        loaded = loader.load_file(f.path)
        expect(loaded).to eq(bytecode)
      end
    end
  end
end