# frozen_string_literal: true

require "uri"

module PremierApi
  # Runtime configuration for the Premier API client.
  class Configuration
    # Base URL of the Premier API service (e.g. "https://your-server:5000")
    attr_accessor :base_url

    # Basic Auth credentials — matches a user defined in Premier
    attr_accessor :username, :password

    # Accounting unit ID — sent as the "ID-UJ" header with every request
    attr_accessor :id_uj

    # HTTP timeout in seconds (Premier docs say max processing is 2 min)
    attr_accessor :timeout

    # Optional logger (anything responding to #info / #debug / #error)
    attr_accessor :logger

    def initialize
      @base_url = nil
      @username = nil
      @password = nil
      @id_uj    = nil
      @timeout  = 120
      @logger   = nil
    end

    def validate!
      validate_presence!(:base_url, base_url)
      validate_presence!(:username, username)
      validate_presence!(:password, password)
      validate_presence!(:id_uj, id_uj)
      validate_timeout!
      normalize_base_url!
    end

    private

    def validate_presence!(name, value)
      return unless value.nil? || value.to_s.strip.empty?

      raise ConfigurationError, "#{name} is required"
    end

    def validate_timeout!
      return if timeout.is_a?(Numeric) && timeout.positive?

      raise ConfigurationError, "timeout must be a positive number"
    end

    def normalize_base_url!
      candidate = base_url.to_s.strip.sub(%r{/+\z}, "")
      uri = URI.parse(candidate)

      raise ConfigurationError, "base_url must be an http or https URL" unless uri.is_a?(URI::HTTP) && uri.host

      @base_url = candidate
    rescue URI::InvalidURIError
      raise ConfigurationError, "base_url must be a valid URL"
    end
  end
end
