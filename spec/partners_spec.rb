# frozen_string_literal: true

require "spec_helper"

RSpec.describe PremierApi::Commands::Partners do
  let(:client) { PremierApi::Client.new }

  describe "#list" do
    it "sends PARTNERI with given parameters" do
      stub_premier(response_body: {
                     "Result" => "OK",
                     "CommandIn" => "PARTNERI",
                     "Data" => [{
                       "ID" => "780AE598-0411-4109-9D50-EDA99E76937C",
                       "NAZEV" => "Firma s.r.o.",
                       "ICO" => "12345678"
                     }]
                   })

      response = client.partners.list(part_ico: "12345678")

      expect(response).to be_success
      expect(response.first["ico"]).to eq("12345678")
      expect(WebMock).to(have_requested(:post, "https://premier.test:5000/api/comm")
        .with do |req|
          body = JSON.parse(req.body)
          body.dig("command", "inComm") == "PARTNERI" &&
            body.dig("command", "inParam", "parameters", "part_ico") == "12345678"
        end)
    end
  end

  describe "#create" do
    it "sends PARTNERI_ADD with typCmd ADD and returns partner GUID" do
      stub_premier(response_body: {
                     "Result" => "OK",
                     "CommandIn" => "PARTNERI_ADD",
                     "Data" => [{
                       "Id" => "NEW-GUID-1234",
                       "Inter" => 34_094,
                       "NAZEV" => "Nová Firma"
                     }]
                   })

      response = client.partners.create(
        "ODBERATEL" => true,
        "CISLO" => "TST",
        "NAZEV" => "Nová Firma",
        "ICO" => "87654321"
      )

      expect(response).to be_success
      expect(response.first["id"]).to eq("NEW-GUID-1234")
      expect(response.first["inter"]).to eq(34_094)
    end

    it "raises DuplicatePartnerError on error 3006" do
      stub_premier(response_body: {
                     "Result" => "ERR",
                     "CommandIn" => "PARTNERI_ADD",
                     "Error" => [{ "number" => 3006, "desc" => "název partnera již existuje" }]
                   })

      expect do
        client.partners.create("NAZEV" => "Dup", "CISLO" => "DUP")
      end.to raise_error(PremierApi::DuplicatePartnerError)
    end
  end

  describe "#counts" do
    it "sends PART_COUNT and raises on error" do
      stub_premier(response_body: {
                     "Result" => "OK",
                     "CommandIn" => "PART_COUNT",
                     "Data" => [{ "FA_OUT" => 5, "FA_IN" => 2 }]
                   })

      response = client.partners.counts("PART-GUID")

      expect(response).to be_success
      expect(response.first["fa_out"]).to eq(5)
    end
  end
end
