# frozen_string_literal: true

module PremierApi
  # Base error for all Premier API errors
  class Error < StandardError; end

  # Raised when configuration is incomplete
  class ConfigurationError < Error; end

  # Raised when the HTTP request itself fails (network, timeout, etc.)
  class ConnectionError < Error; end

  # Raised when Premier responds with a non-success HTTP status.
  class HttpError < Error
    attr_reader :status, :body

    def initialize(message, status:, body: nil)
      @status = status
      @body = body
      super(message)
    end
  end

  # Raised when Premier returns Result: "ERR"
  class ApiError < Error
    attr_reader :error_number, :command

    def initialize(message, error_number: nil, command: nil)
      @error_number = error_number
      @command      = command
      super(message)
    end
  end

  # Specific well-known Premier error codes
  class DuplicatePartnerError < ApiError; end
  class PartnerNotFoundError < ApiError; end
  class InvalidFormError < ApiError; end
  class SqlError < ApiError; end

  # Maps known error numbers to specific exception classes
  ERROR_MAP = {
    3005 => SqlError,
    3006 => DuplicatePartnerError,
    3007 => PartnerNotFoundError,
    3514 => InvalidFormError
  }.freeze
end
