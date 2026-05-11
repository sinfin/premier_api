# frozen_string_literal: true

module PremierApi
  module Commands
    # Issued invoice operations.
    #
    # Premier commands: FA_OUT, FA_OUT_ADD, FA_OUT_UHR
    #
    class InvoicesOut
      def initialize(client)
        @client = client
      end

      # ── FA_OUT — list / search issued invoices ──────────────────────
      #
      # @param params [Hash] Query parameters:
      #   id_fa     — Invoice ID (GUID)
      #   cis_fa    — Invoice number
      #   cis_obj   — Order number
      #   dokl_r    — Document series
      #   id_part   — Partner ID (GUID)
      #   ico_part  — Company ID (IČO)
      #   dat_od    — Period from (yyyy-MM-dd)
      #   dat_do    — Period to (yyyy-MM-dd)
      #   typ_fa    — "FA" (invoice) or "DOBROPIS" (credit note)
      #   timestamp — Records changed since (yyyy-MM-dd HH:mm:ss)
      # @param query_fields [Array, nil] Optional list of table/field selectors
      # @return [Response]
      #
      def list(query_fields: nil, **params)
        @client.execute("FA_OUT", parameters: params, query_fields: query_fields)
      end

      # ── FA_OUT_ADD — create an issued invoice ──────────────────────
      #
      # @param data [Hash] Invoice fields including nested "FA_POL" for line items
      # @param parameters [Hash] Optional command parameters (e.g. variabl_force: 1)
      # @return [Response]
      #
      def create(data, parameters: {})
        @client.execute!("FA_OUT_ADD", parameters: parameters, data: data)
      end

      # ── FA_OUT_UHR — record a payment on an issued invoice ─────────
      #
      # @param id_fa [String] Invoice ID (GUID)
      # @param amount [Numeric] Payment amount
      # @param date [String] Payment date (yyyy-MM-dd)
      # @return [Response]
      #
      def record_payment(id_fa, amount:, date:, **params)
        @client.execute!(
          "FA_OUT_UHR",
          parameters: { id_fa: id_fa }.merge(params),
          data: { "CASTKA" => amount, "DATUM" => date }
        )
      end
    end
  end
end
