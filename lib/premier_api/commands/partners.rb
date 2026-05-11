# frozen_string_literal: true

module PremierApi
  module Commands
    # Partner (address book) operations.
    #
    # Premier commands: PARTNERI, PARTNERI_ADD, PART_COUNT
    #
    class Partners
      def initialize(client)
        @client = client
      end

      # ── PARTNERI — list / search partners ───────────────────────────
      #
      # @param params [Hash] Query parameters:
      #   part_typ   — "OD" (customers), "DO" (suppliers), "FULL" (all)
      #   part_ico   — Company ID (IČO)
      #   part_dic   — Tax ID (DIČ)
      #   part_id    — Partner ID (GUID)
      #   part_cis   — Short code (CISLO)
      #   part_nazev — Partner name
      #   e_mail     — E-mail contact
      #   part_adr   — 0/1 include addresses
      #   part_kon   — 0/1 include contacts
      #   timestamp  — Records changed since (yyyy-MM-dd HH:mm:ss)
      # @return [Response]
      #
      def list(**params)
        @client.execute("PARTNERI", parameters: params)
      end

      # ── PARTNERI_ADD — create or update partner ─────────────────────
      #
      # @param data [Hash] Partner fields (NAZEV, ICO, DIC, ULICE, PSC, MESTO, etc.)
      # @return [Response] On success, Data contains the created partner with its ID
      #
      def create(data)
        @client.execute!("PARTNERI_ADD", parameters: { typCmd: "ADD" }, data: data)
      end

      # @param id_part [String] Partner GUID to update
      # @param data [Hash] Partner fields to update
      # @return [Response]
      #
      def update(id_part, data)
        @client.execute!("PARTNERI_ADD", parameters: { typCmd: "UPD", id_part: id_part }, data: data)
      end

      # ── PART_COUNT — invoice/order counts per partner ───────────────
      def counts(id_part)
        @client.execute!("PART_COUNT", parameters: { part_id: id_part })
      end
    end
  end
end
