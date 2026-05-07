# SuperInstance FLUX Runtime
[![Ruby Gem](https://img.shields.io/gem/v/superinstance-flux-runtime?style=flat&label=gem)](https://rubygems.org/gems/superinstance-flux-runtime)


A pure Ruby implementation of the FLUX ISA v3.0 virtual machine with runtime metaprogramming capabilities.

## Overview

FLUX (Fleet Language for Unified eXecution) is a register-based bytecode instruction set architecture designed for multi-agent fleet coordination. This gem provides a complete Ruby implementation including:

- **Virtual Machine**: Full FLUX ISA v3.0 execution environment
- **Assembler**: Text assembly to FLUX bytecode
- **Disassembler**: FLUX bytecode to human-readable text
- **Loader**: Binary bytecode file loading with header support
- **Runtime Opcode Registration**: Define custom opcodes at runtime
- **Agent Shell**: PLATO-integrated agent with method_missing capability lookup

## Installation

```ruby
gem install superinstance-flux-runtime
```

Or add to your Gemfile:

```ruby
gem 'superinstance-flux-runtime'
```

## Quick Start

```ruby
require 'superinstance-flux-runtime'

# Create a VM
vm = Flux::FluxVM.new

# Set some registers
vm.gp[9] = 2   # R9 = 2
vm.gp[10] = 3  # R10 = 3

# Load bytecode: IAdd R8, R9, R10
bytecode = [0x21, 8, 9, 10].pack('C*')
vm.load(bytecode)
vm.step

puts vm.gp[8]  # => 5
```

## Assembler

Convert text assembly to bytecode:

```ruby
asm = Flux::Assembler.new
bytecode = asm.assemble(<<~ASM)
  IADD R8, R9, R10   # R8 = R9 + R10
  IMUL R8, R8, R9    # R8 = R8 * R9
  HALT
ASM

vm = Flux::FluxVM.new
vm.load(bytecode)
vm.run
```

## Disassembler

Convert bytecode back to text:

```ruby
dis = Flux::Disassembler.new
puts dis.disassemble(bytecode)
# Output:
# 00000000: IAdd R8, R9, R10
# 00000004: IMul R8, R8, R9
# 00000008: Halt
```

## Bytecode File Format

FLUX bytecode files may have a 16-byte header:

```
Offset  Size  Description
------  ----  -----------
0x00    4     Magic: "FLUX"
0x04    2     Version (major, minor)
0x06    2     Flags
0x08    4     Entry point function index
0x0C    4     Reserved
0x10    N     Bytecode data
```

The `Loader` class automatically strips this header when loading files.

## Register Model

| Register | Name | Purpose |
|----------|------|---------|
| R0-R7 | — | General-purpose, caller-saved |
| R8 | RV | Return value |
| R9 | A0 | First function argument |
| R10 | A1 | Second function argument |
| R11 | SP | Stack pointer (descends) |
| R12 | FP | Frame pointer |
| R13 | FL | Flags register |
| R14 | TP | Temporary / reserved |
| R15 | LR | Link register |

## Instruction Formats

| Format | Size | Description |
|--------|------|-------------|
| A | 1 byte | Opcode only (Halt, Nop, Ret, etc.) |
| B | 3 bytes | Opcode + Rd + Rs (Push, Pop, IMov, etc.) |
| C | 4 bytes | Opcode + Rd + Ra + Rb (arithmetic, comparisons) |
| D | 4 bytes | Opcode + Rd + imm16 (IInc, IDec, StackAlloc) |
| E | 5 bytes | Opcode + Rd + Rbase + off16 (memory ops) |
| G | 2+N bytes | Opcode + length + payload (jumps, calls, A2A) |

## Opcode Table

### Control Flow (0x00-0x0F)

| Hex | Name | Format | Description |
|-----|------|--------|-------------|
| 0x00 | Halt | A | Stop execution |
| 0x01 | Nop | A | No operation |
| 0x02 | Ret | A | Return from function |
| 0x03 | Jump | G | PC += offset16 (signed) |
| 0x04 | JumpIf | G | If Rd != 0, PC += offset |
| 0x05 | JumpIfNot | G | If Rd == 0, PC += offset |
| 0x06 | Call | G | Call function at index |
| 0x07 | CallIndirect | G | Call via register address |
| 0x08 | Yield | A | Pause execution |
| 0x09 | Panic | A | Abort with error |
| 0x0A | Unreachable | A | Trap (should not execute) |

### Stack & Moves (0x10-0x1F, 0x20-0x2F)

| Hex | Name | Format | Description |
|-----|------|--------|-------------|
| 0x10 | Push | B | stack[SP++] = GP[Rs] |
| 0x11 | Pop | B | GP[Rd] = stack[--SP] |
| 0x12 | Dup | B | GP[Rd] = GP[Rs] |
| 0x13 | Swap | B | swap(GP[Ra], GP[Rb]) |
| 0x20 | IMov | B | GP[Rd] = GP[Rs] |
| 0x21 | IAdd | C | GP[Rd] = GP[Ra] + GP[Rb] |
| 0x22 | ISub | C | GP[Rd] = GP[Ra] - GP[Rb] |
| 0x23 | IMul | C | GP[Rd] = GP[Ra] * GP[Rb] |
| 0x24 | IDiv | C | GP[Rd] = GP[Ra] / GP[Rb] |
| 0x25 | IMod | C | GP[Rd] = GP[Ra] % GP[Rb] |

### Integer Arithmetic (0x20-0x3F)

| Hex | Name | Format | Description |
|-----|------|--------|-------------|
| 0x26 | INeg | C | GP[Rd] = -GP[Ra] |
| 0x27 | IAbs | C | GP[Rd] = abs(GP[Ra]) |
| 0x28 | IInc | D | GP[Rd] += imm16 |
| 0x29 | IDec | D | GP[Rd] -= imm16 |
| 0x2A | IMin | C | GP[Rd] = min(Ra, Rb) |
| 0x2B | IMax | C | GP[Rd] = max(Ra, Rb) |
| 0x2C | IAnd | C | GP[Rd] = Ra & Rb |
| 0x2D | IOr | C | GP[Rd] = Ra \| Rb |
| 0x2E | IXor | C | GP[Rd] = Ra ^ Rb |
| 0x2F | IShl | C | GP[Rd] = Ra << (Rb & 31) |
| 0x30 | IShr | C | GP[Rd] = Ra >> (Rb & 31) |
| 0x31 | INot | C | GP[Rd] = ~Ra |

### Comparisons (0x32-0x37)

| Hex | Name | Format | Description |
|-----|------|--------|-------------|
| 0x32 | ICmpEq | C | Rd = (Ra == Rb) ? 1 : 0 |
| 0x33 | ICmpNe | C | Rd = (Ra != Rb) ? 1 : 0 |
| 0x34 | ICmpLt | C | Rd = (Ra < Rb) ? 1 : 0 |
| 0x35 | ICmpLe | C | Rd = (Ra <= Rb) ? 1 : 0 |
| 0x36 | ICmpGt | C | Rd = (Ra > Rb) ? 1 : 0 |
| 0x37 | ICmpGe | C | Rd = (Ra >= Rb) ? 1 : 0 |

### Float Arithmetic (0x40-0x5F)

| Hex | Name | Format | Description |
|-----|------|--------|-------------|
| 0x40 | FMov | B | FP[Rd] = FP[Rs] |
| 0x41 | FAdd | C | FP[Rd] = Ra + Rb |
| 0x42 | FSub | C | FP[Rd] = Ra - Rb |
| 0x43 | FMul | C | FP[Rd] = Ra * Rb |
| 0x44 | FDiv | C | FP[Rd] = Ra / Rb |
| 0x45 | FMod | C | FP[Rd] = Ra % Rb |
| 0x46 | FNeg | C | FP[Rd] = -Ra |
| 0x47 | FAbs | C | FP[Rd] = abs(Ra) |
| 0x48 | FSqrt | C | FP[Rd] = sqrt(Ra) |
| 0x49 | FFloor | C | FP[Rd] = floor(Ra) |
| 0x4A | FCeil | C | FP[Rd] = ceil(Ra) |
| 0x4B | FRound | C | FP[Rd] = round(Ra) |
| 0x4C | FMin | C | FP[Rd] = min(Ra, Rb) |
| 0x4D | FMax | C | FP[Rd] = max(Ra, Rb) |
| 0x4E | FSin | C | FP[Rd] = sin(Ra) |
| 0x4F | FCos | C | FP[Rd] = cos(Ra) |
| 0x50 | FExp | C | FP[Rd] = exp(Ra) |
| 0x51 | FLog | C | FP[Rd] = log(Ra) |

### Memory Operations (0x70-0x79)

| Hex | Name | Format | Description |
|-----|------|--------|-------------|
| 0x70 | Load8 | E | GP[Rd] = mem[Rb+off] (u8) |
| 0x71 | Load16 | E | GP[Rd] = mem[Rb+off] (u16) |
| 0x72 | Load32 | E | GP[Rd] = mem[Rb+off] (i32) |
| 0x73 | Load64 | E | GP[Rd] = mem[Rb+off] (u64) |
| 0x74 | Store8 | E | mem[Rb+off] = GP[Rs] (u8) |
| 0x75 | Store16 | E | mem[Rb+off] = GP[Rs] (u16) |
| 0x76 | Store32 | E | mem[Rb+off] = GP[Rs] (i32) |
| 0x77 | Store64 | E | mem[Rb+off] = GP[Rs] (u64) |
| 0x78 | LoadAddr | E | GP[Rd] = Rb + off |
| 0x79 | StackAlloc | D | SP -= size; Rd = new SP |

### A2A Communication (0x80-0x89)

| Hex | Name | Format | Description |
|-----|------|--------|-------------|
| 0x80 | ASend | G | Send message to agent |
| 0x81 | ARecv | G | Receive from agent |
| 0x82 | AAsk | G | Request-response |
| 0x83 | ATell | G | Fire-and-forget |
| 0x84 | ADelegate | G | Delegate execution |
| 0x85 | ABroadcast | G | Broadcast to all |
| 0x86 | ASubscribe | G | Subscribe to channel |
| 0x87 | AWait | G | Block on condition |
| 0x88 | ATrust | G | Establish trust |
| 0x89 | AVerify | G | Verify trust |

### Bitwise (0xA0-0xA5)

| Hex | Name | Format | Description |
|-----|------|--------|-------------|
| 0xA0 | BAnd | C | GP[Rd] = Ra & Rb |
| 0xA1 | BOr | C | GP[Rd] = Ra \| Rb |
| 0xA2 | BXor | C | GP[Rd] = Ra ^ Rb |
| 0xA3 | BShl | C | GP[Rd] = Ra << (Rb & 31) |
| 0xA4 | BShr | C | GP[Rd] = Ra >> (Rb & 31) |
| 0xA5 | BNot | C | GP[Rd] = ~Ra |

### Vector (0xB0-0xB4)

| Hex | Name | Format | Description |
|-----|------|--------|-------------|
| 0xB0 | VLoad | E | Load vector from memory |
| 0xB1 | VStore | E | Store vector to memory |
| 0xB2 | VAdd | C | V[Rd][i] = V[Ra][i] + V[Rb][i] |
| 0xB3 | VMul | C | V[Rd][i] = V[Ra][i] * V[Rb][i] |
| 0xB4 | VDot | C | V[Rd] = sum(V[Ra][i] * V[Rb][i]) |

## Runtime Opcode Registration

The key feature of this Ruby implementation is the ability to register custom FLUX opcodes at runtime:

```ruby
require 'superinstance-flux-runtime'

# Define a custom opcode
Flux::Runtime::Opcode.define(0xF0, format: :C) do |vm, rd, ra, rb|
  # Custom: double the second operand before adding
  vm.gp[rd] = vm.gp[ra] + vm.gp[rb] * 2
end

# Use it in bytecode
vm = Flux::FluxVM.new
vm.gp[9] = 10
vm.gp[10] = 5

bytecode = [0xF0, 8, 9, 10].pack('C*')
vm.load(bytecode)
vm.step

puts vm.gp[8]  # => 20 (10 + 5*2)
```

## Agent Shell

The `Flux::Runtime::Agent` class provides a convenient wrapper with `method_missing` for PLATO capability lookup:

```ruby
require 'superinstance-flux-runtime'

agent = Flux::Runtime::Agent.new(plato_client: plato, vessel_id: 'my-agent')

# Load and run bytecode
agent.load(bytecode)
agent.run

# Unknown methods checked against PLATO capabilities
result = agent.learned_capability(args)
```

## CLI

```bash
# Run bytecode
flux run program.flux

# Assemble
flux asm source.asm

# Disassemble
flux dis program.flux

# Interactive REPL
flux repl
```

## Development

Run tests:

```bash
rspec spec/
```

Check syntax:

```bash
ruby -c lib/superinstance/flux-runtime/*.rb
```

## Architecture

```
lib/
  superinstance-flux-runtime.rb    # Main require file
  superinstance/
    flux-runtime/
      version.rb                   # Version constant
      flux_vm.rb                  # Main VM implementation
      opcode.rb                   # Opcode registry
      assembler.rb                # Text -> bytecode
      disassembler.rb            # Bytecode -> text
      loader.rb                  # File loading
      exceptions.rb              # Error classes
      runtime/
        opcode.rb                # Runtime opcode registration
        agent.rb                 # Agent shell with method_missing
      cli.rb                     # CLI interface
spec/
  flux_vm_spec.rb                 # VM tests
```

## License

MIT