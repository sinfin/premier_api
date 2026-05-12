# frozen_string_literal: true

require "spec_helper"

RSpec.describe PremierApi::Commands::InvoicesOut do
  let(:client) { PremierApi::Client.new }

  describe "#list" do
    it "sends FA_OUT with parameters" do
      stub_premier(response_body: {
                     "Result" => "OK",
                     "CommandIn" => "FA_OUT",
                     "Data" => [{
                       "INTER" => 42,
                       "CISLO" => 1,
                       "CELKEM" => 1210.0,
                       "ID" => "FA-GUID-1"
                     }]
                   })

      response = client.invoices_out.list(id_part: "PART-GUID")

      expect(response).to be_success
      expect(response.data.length).to eq(1)
    end
  end

  describe "#create" do
    it "sends FA_OUT_ADD with data including nested FA_POL" do
      stub_premier(response_body: {
                     "Result" => "OK",
                     "CommandIn" => "FA_OUT_ADD",
                     "Data" => {
                       "id_fa" => "NEW-FA-GUID",
                       "cislo_fa" => 2_025_001.0,
                       "inter_fa" => 555
                     }
                   })

      response = client.invoices_out.create({
                                              "ID_PAR" => "PART-GUID-123",
                                              "DATUM_VYS" => "2025-01-15",
                                              "DATUM_SPL" => "2025-01-29",
                                              "DATUM_USK" => "2025-01-15",
                                              "CELKEM" => 363.0,
                                              "FA_POL" => [
                                                {
                                                  "TEXT" => "Widget",
                                                  "MNOZSTVI" => 3,
                                                  "CENA_MJ" => 100.0,
                                                  "CENA" => 300.0,
                                                  "SAZBA_DPH" => 21.0,
                                                  "KOD_DPH" => "15",
                                                  "CENA_DPH" => 63.0,
                                                  "MJ" => "pcs"
                                                }
                                              ]
                                            })

      expect(response).to be_success
      expect(response.first["id_fa"]).to eq("NEW-FA-GUID")
      expect(response.first["cislo_fa"]).to eq(2_025_001.0)

      expect(WebMock).to(have_requested(:post, "https://premier.test:5000/api/comm")
        .with do |req|
          body = JSON.parse(req.body)
          body.dig("command", "inComm") == "FA_OUT_ADD" &&
            body.dig("Data", "ID_PAR") == "PART-GUID-123" &&
            body.dig("Data", "FA_POL").is_a?(Array) &&
            body.dig("Data", "FA_POL", 0, "TEXT") == "Widget"
        end)
    end

    it "passes additional parameters like variabl_force" do
      stub_premier(response_body: {
                     "Result" => "OK",
                     "CommandIn" => "FA_OUT_ADD",
                     "Data" => [{ "ID" => "X", "CISLO" => 1 }]
                   })

      client.invoices_out.create(
        { "ID_PAR" => "P1", "CELKEM" => 100, "DATUM_VYS" => "2025-01-01" },
        parameters: { variabl_force: 1 }
      )

      expect(WebMock).to(have_requested(:post, "https://premier.test:5000/api/comm")
        .with do |req|
          body = JSON.parse(req.body)
          body.dig("command", "inParam", "parameters", "variabl_force") == 1
        end)
    end
  end
end
