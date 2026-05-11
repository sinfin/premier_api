# frozen_string_literal: true

require "faraday"
require "json"

module PremierApi
  # Low-level HTTP client that talks to the Premier API.
  #
  # All communication is HTTP POST to /api/comm with:
  #   - Basic Auth (username/password matching a Premier user)
  #   - Header "ID-UJ" identifying the accounting unit
  #   - JSON body with the command payload
  #
  # Usage:
  #   client = PremierApi::Client.new          # uses global config
  #   client = PremierApi::Client.new(config)  # uses explicit config
  #
  class Client
    ENDPOINT = "/api/comm"

    attr_reader :config

    def initialize(config = nil)
      @config = config || PremierApi.configuration
      @config.validate!
    end

    # ── High-level command modules ──────────────────────────────────

    def partners
      @partners ||= Commands::Partners.new(self)
    end

    def invoices_out
      @invoices_out ||= Commands::InvoicesOut.new(self)
    end

    # Read-only connection check.
    def ping
      execute!("SAZBY_DPH")
      true
    end

    # ── Generic command execution ───────────────────────────────────

    # Sends any command to Premier and returns a Response object.
    #
    #   client.execute("PARTNERI", parameters: { part_typ: "OD" })
    #   client.execute("PARTNERI_ADD", parameters: { typCmd: "ADD" }, data: { ... })
    #
    def execute(command_name, parameters: {}, data: nil, query_fields: nil, query_condition: nil)
      payload = build_payload(command_name, parameters, data, query_fields, query_condition)
      log(:debug, "Premier API request: #{command_name}")

      http_response = connection.post(ENDPOINT) do |req|
        req.body = payload.to_json
      end

      raise_http_error!(http_response) unless http_response.success?

      parsed = JSON.parse(http_response.body)
      log(:debug, "Premier API response: status=#{http_response.status} result=#{parsed['Result'] || parsed['result']}")
      Response.new(parsed)
    rescue Faraday::Error => e
      raise ConnectionError, "Premier API connection failed: #{e.message}"
    rescue JSON::ParserError => e
      raise Error, "Invalid JSON response from Premier API: #{e.message}"
    end

    # Same as execute but raises on error responses
    def execute!(command_name, **kwargs)
      execute(command_name, **kwargs).raise_on_error!
    end

    private

    def build_payload(command_name, parameters, data, query_fields, query_condition)
      payload = {
        "command" => {
          "inComm" => command_name,
          "inParam" => {
            "parameters" => stringify_keys(parameters)
          }
        }
      }

      # queryCondition is placed inside "command"
      payload["command"]["queryCondition"] = query_condition if query_condition

      # queryFields is placed at the top level alongside "command"
      payload["queryFields"] = query_fields if query_fields

      # Data is placed at the top level alongside "command"
      payload["Data"] = stringify_keys(data) if data

      payload
    end

    def stringify_keys(hash)
      case hash
      when nil
        {}
      when Hash
        hash.each_with_object({}) do |(k, v), result|
          result[k.to_s] = stringify_keys(v)
        end
      when Array
        hash.map { |value| stringify_keys(value) }
      else
        hash
      end
    end

    def connection
      @connection ||= Faraday.new(url: config.base_url) do |f|
        f.headers["Content-Type"] = "application/json"
        f.headers["Accept"]       = "application/json"
        f.headers["ID-UJ"]        = config.id_uj.to_s
        f.request :authorization, :basic, config.username, config.password
        f.options.timeout      = config.timeout
        f.options.open_timeout = 10
        f.adapter Faraday.default_adapter
      end
    end

    def raise_http_error!(http_response)
      raise HttpError.new(
        "Premier API HTTP error: #{http_response.status}",
        status: http_response.status,
        body: http_response.body
      )
    end

    def log(level, message)
      return unless config.logger

      config.logger.public_send(level, "[PremierApi] #{message}")
    end
  end
end
