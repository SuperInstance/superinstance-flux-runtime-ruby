# frozen_string_literal: true

module Flux
  VERSION = '1.0.0'
end

require_relative 'superinstance/flux-runtime/version'
require_relative 'superinstance/flux-runtime/flux_vm'
require_relative 'superinstance/flux-runtime/opcode'
require_relative 'superinstance/flux-runtime/assembler'
require_relative 'superinstance/flux-runtime/disassembler'
require_relative 'superinstance/flux-runtime/loader'
require_relative 'superinstance/flux-runtime/exceptions'
require_relative 'superinstance/flux-runtime/runtime/opcode'
require_relative 'superinstance/flux-runtime/runtime/agent'
require_relative 'superinstance/flux-runtime/cli'

module Superinstance
  module Flux
    Runtime = Flux
  end
end