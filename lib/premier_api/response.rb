# frozen_string_literal: true

module PremierApi
  # Wraps a parsed Premier API JSON response.
  #
  # Successful response example:
  #   { "Result"=>"OK", "CommandIn"=>"PARTNERI_ADD", "Data"=>[...] }
  #
  # Error response example:
  #   { "Result"=>"ERR", "CommandIn"=>"FA_OUT", "Error"=>[{"number"=>900, "desc"=>"..."}] }
  #
  class Response
    attr_reader :raw, :result, :command, :data, :errors, :warning

    def initialize(parsed_json)
      @raw     = parsed_json
      @result  = parsed_json["Result"] || parsed_json["result"]
      @command = parsed_json["CommandIn"] || parsed_json["commandin"]
      @data    = normalize_data(parsed_json["Data"] || parsed_json["data"])
      @errors  = parsed_json["Error"] || parsed_json["error"]
      @warning = parsed_json["Warning"] || parsed_json["warning"]
    end

    def success?
      result&.upcase == "OK"
    end

    def error?
      !success?
    end

    # Returns the first error description, or nil
    def error_message
      return nil if errors.nil?
      return errors if errors.is_a?(String) && !errors.empty?

      return unless errors.is_a?(Array) && errors.any?

      errors.first&.dig("desc") || errors.first&.dig("Desc")
    end

    # Returns the first error number, or nil
    def error_number
      return nil unless errors.is_a?(Array) && errors.any?

      number = errors.first&.dig("number") || errors.first&.dig("Number")
      Integer(number, exception: false)
    end

    # Raises an appropriate ApiError if the response is an error
    def raise_on_error!
      return self if success?

      klass = ERROR_MAP.fetch(error_number, ApiError)
      raise klass.new(
        error_message || "Premier API error (#{result})",
        error_number: error_number,
        command: command
      )
    end

    # Convenience: first record from Data array
    def first
      data.is_a?(Array) ? data.first : data
    end

    private

    def normalize_data(value)
      case value
      when Array
        value.map { |item| normalize_data(item) }
      when Hash
        value.transform_keys { |key| normalize_key(key) }
             .transform_values { |item| normalize_data(item) }
      else
        value
      end
    end

    def normalize_key(key)
      key.to_s
         .gsub(/([a-z\d])([A-Z])/, '\1_\2')
         .tr("-", "_")
         .downcase
    end
  end
end
