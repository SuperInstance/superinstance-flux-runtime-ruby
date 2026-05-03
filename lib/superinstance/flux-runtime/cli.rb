# frozen_string_literal: true

require_relative 'flux_vm'
require_relative 'assembler'
require_relative 'disassembler'
require_relative 'loader'

module Flux
  # Command-line interface for FLUX VM
  class CLI
    def self.run(args)
      new.run(args)
    end

    def run(args)
      command = args[0]
      path = args[1]

      case command
      when 'run'
        run_bytecode(path)
      when 'asm'
        assemble_file(path)
      when 'dis'
        disassemble_file(path)
      when 'repl'
        start_repl
      when 'help', nil
        print_help
      else
        $stderr.puts "Unknown command: #{command}"
        print_help
        exit 1
      end
    end

    private

    def run_bytecode(path)
      unless path
        $stderr.puts 'Error: No file specified'
        exit 1
      end

      loader = Loader.new
      bytecode = loader.load_file(path)

      vm = FluxVM.new
      vm.load(bytecode)

      trap('INT') do
        $stderr.puts "\nInterrupted"
        exit 1
      end

      vm.run

      puts "VM state: #{vm.state}"
      puts "Cycles: #{vm.stats[:cycles]}"
      puts "Instructions: #{vm.stats[:instruction_count]}"
      puts "Registers: #{vm.regs}"
    end

    def assemble_file(path)
      unless path
        $stderr.puts 'Error: No file specified'
        exit 1
      end

      source = File.read(path)
      asm = Assembler.new
      bytecode = asm.assemble(source)

      output_path = path.sub(/\.asm$/, '.flux')
      output_path = "#{path}.flux" unless path.include?('.')

      File.binwrite(output_path, bytecode)
      puts "Assembled: #{path} -> #{output_path} (#{bytecode.bytesize} bytes)"
    end

    def disassemble_file(path)
      unless path
        $stderr.puts 'Error: No file specified'
        exit 1
      end

      loader = Loader.new
      bytecode = loader.load_file(path)

      dis = Disassembler.new
      puts dis.disassemble(bytecode)
    end

    def start_repl
      puts 'FLUX REPL v1.0.0'
      puts 'Type "help" for commands, "quit" to exit'
      puts

      vm = FluxVM.new
      loader = Loader.new
      asm = Assembler.new

      loop do
        print 'flux> '
        line = gets
        break unless line

        line = line.strip
        next if line.empty?

        case line
        when 'quit', 'exit', 'q'
          break
        when 'help', '?'
          puts 'Commands:'
          puts '  run          - Run loaded bytecode'
          puts '  step         - Step one instruction'
          puts '  regs         - Show registers'
          puts '  state        - Show VM state'
          puts '  reset        - Reset VM'
          puts '  load <file>  - Load bytecode file'
          puts '  asm <code>   - Assemble and load'
          puts '  dis          - Disassemble loaded bytecode'
          puts '  quit         - Exit REPL'
        when 'run'
          vm.run
          puts "State: #{vm.state}"
        when 'step'
          vm.step
          puts "State: #{vm.state}"
        when 'regs'
          puts vm.regs.inspect
        when 'state'
          puts "State: #{vm.state}"
          puts "PC: #{vm.pc}"
          puts "SP: #{vm.sp}"
        when 'reset'
          vm.reset
          puts 'VM reset'
        when /^load\s+(.+)$/
          path = $1
          bytecode = loader.load_file(path)
          vm.load(bytecode)
          puts "Loaded #{bytecode.bytesize} bytes"
        when /^asm\s+(.+)$/
          code = $1
          begin
            bytecode = asm.assemble(code)
            vm.load(bytecode)
            puts "Assembled #{bytecode.bytesize} bytes"
          rescue => e
            puts "Error: #{e.message}"
          end
        when 'dis'
          dis = Disassembler.new
          # Disassemble what's in memory
          puts dis.disassemble(vm.instance_variable_get(:memory).pack('C*'))
        else
          puts "Unknown command: #{line}"
        end
      end
    end

    def print_help
      puts <<~HELP
        FLUX Runtime v1.0.0
        Pure Ruby FLUX ISA v3.0 Virtual Machine

        Usage: flux <command> [options]

        Commands:
          run <file>    Run a FLUX bytecode file
          asm <file>    Assemble .asm file to .flux
          dis <file>    Disassemble .flux to .asm
          repl          Start interactive REPL
          help          Show this help

        Examples:
          flux run program.flux
          flux asm source.asm
          flux dis program.flux
      HELP
    end
  end
end

# Run CLI if executed directly
if $PROGRAM_NAME == __FILE__ || File.basename($PROGRAM_NAME) == 'flux'
  Flux::CLI.run(ARGV)
end