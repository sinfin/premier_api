# frozen_string_literal: true

Gem::Specification.new do |spec|
  spec.name          = "premier_api"
  spec.version       = "0.1.0"
  spec.authors       = ["Martin Dedek"]
  spec.email         = ["martin@sinfin.cz"]

  spec.summary       = "Ruby wrapper for Premier System API"
  spec.description   = "HTTP client for Premier System accounting software API. " \
                        "Supports partner management (PARTNERI, PARTNERI_ADD), " \
                        "issued invoices (FA_OUT, FA_OUT_ADD), received invoices, " \
                        "warehouse, orders and more."
  spec.homepage      = "https://github.com/sinfin/premier_api"
  spec.license       = "MIT"
  spec.required_ruby_version = ">= 3.0"

  spec.files         = Dir["lib/**/*", "README.md", "LICENSE.txt"]
  spec.require_paths = ["lib"]

  spec.add_dependency "faraday", "~> 2.0"

  spec.add_development_dependency "rspec", "~> 3.0"
  spec.add_development_dependency "rubocop", "~> 1.0"
  spec.add_development_dependency "webmock", "~> 3.0"
end
