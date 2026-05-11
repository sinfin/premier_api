# frozen_string_literal: true

require_relative "premier_api/version"
require_relative "premier_api/configuration"
require_relative "premier_api/client"
require_relative "premier_api/response"
require_relative "premier_api/errors"
require_relative "premier_api/commands/partners"
require_relative "premier_api/commands/invoices_out"

module PremierApi
  class << self
    attr_writer :configuration

    def configuration
      @configuration ||= Configuration.new
    end

    def configure
      yield(configuration)
    end

    def reset!
      @configuration = Configuration.new
    end
  end
end
