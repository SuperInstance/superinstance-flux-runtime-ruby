# frozen_string_literal: true

Gem::Specification.new do |spec|
  spec.name = 'superinstance-flux-runtime'
  spec.version = '1.0.0'
  spec.summary = 'Pure Ruby FLUX ISA v3.0 virtual machine with runtime metaprogramming'
  spec.description = <<~DESC
    A pure Ruby implementation of the FLUX ISA v3.0 virtual machine.
    Supports register-based execution, bytecode loading, assembly/disassembly,
    and runtime metaprogramming for agent capabilities.
  DESC
  spec.authors = ['SuperInstance']
  spec.email = 'engineering@superinstance.dev'
  spec.license = 'MIT'
  spec.homepage = 'https://github.com/SuperInstance/superinstance-flux-runtime'
  spec.files = Dir['lib/**/*.rb']
  spec.bindir = 'exe'
  spec.executables = ['flux']
  spec.required_ruby_version = '>= 3.0'
  spec.add_development_dependency 'rspec', '~> 3.12'
end