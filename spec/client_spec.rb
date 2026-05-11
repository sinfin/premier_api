# frozen_string_literal: true

require "spec_helper"

RSpec.describe PremierApi::Client do
  let(:client) { described_class.new }

  describe "#execute" do
    it "sends a POST to /api/comm with correct headers" do
      stub = stub_premier(response_body: { "Result" => "OK", "CommandIn" => "SAZBY_DPH", "Data" => [] })

      client.execute("SAZBY_DPH")

      expect(stub).to have_been_requested
      expect(WebMock).to have_requested(:post, "https://premier.test:5000/api/comm")
        .with(
          headers: {
            "Content-Type" => "application/json",
            "ID-UJ" => "1",
            "Authorization" => /Basic/
          }
        )
    end

    it "returns a Response on success" do
      stub_premier(response_body: {
                     "Result" => "OK",
                     "CommandIn" => "SAZBY_DPH",
                     "Data" => [{ "KOD_DPH" => "15", "SAZBA_DPH" => 21.0 }]
                   })

      response = client.execute("SAZBY_DPH")

      expect(response).to be_a(PremierApi::Response)
      expect(response).to be_success
      expect(response.data.first["KOD_DPH"]).to eq("15")
    end

    it "returns an error Response when Premier returns ERR" do
      stub_premier(response_body: {
                     "Result" => "ERR",
                     "CommandIn" => "FA_OUT",
                     "Error" => [{ "number" => 900, "desc" => "Invalid column name 'inter'." }]
                   })

      response = client.execute("FA_OUT", parameters: { id_fa: "xxx" })

      expect(response).to be_error
      expect(response.error_number).to eq(900)
      expect(response.error_message).to include("Invalid column")
    end

    it "builds command JSON with parameters, data, and queryFields" do
      stub_premier(response_body: { "Result" => "OK", "CommandIn" => "FA_OUT", "Data" => [] })

      client.execute(
        "FA_OUT",
        parameters: { id_part: "abc-123" },
        query_fields: [{ "tableName" => "FA_OUT", "tableFields" => "INTER,CISLO" }]
      )

      expect(WebMock).to(have_requested(:post, "https://premier.test:5000/api/comm")
        .with do |req|
          body = JSON.parse(req.body)
          body.dig("command", "inComm") == "FA_OUT" &&
            body.dig("command", "inParam", "parameters", "id_part") == "abc-123" &&
            body["queryFields"].is_a?(Array)
        end)
    end

    it "stringifies nested hash keys inside arrays" do
      stub_premier(response_body: { "Result" => "OK", "CommandIn" => "FA_OUT_ADD", "Data" => [] })

      client.execute(
        "FA_OUT_ADD",
        data: { fa_pol: [{ text: "Widget", mnozstvi: 1 }] }
      )

      expect(WebMock).to(have_requested(:post, "https://premier.test:5000/api/comm")
        .with do |req|
          body = JSON.parse(req.body)
          body.dig("Data", "fa_pol", 0, "text") == "Widget"
        end)
    end
  end

  describe "#ping" do
    it "runs a read-only command and returns true" do
      stub_premier(response_body: { "Result" => "OK", "CommandIn" => "SAZBY_DPH", "Data" => [] })

      response = client.ping

      expect(response).to be(true)
      expect(WebMock).to(have_requested(:post, "https://premier.test:5000/api/comm")
        .with do |req|
          JSON.parse(req.body).dig("command", "inComm") == "SAZBY_DPH"
        end)
    end
  end

  describe "#execute!" do
    it "raises ApiError on ERR result" do
      stub_premier(response_body: {
                     "Result" => "ERR",
                     "CommandIn" => "PARTNERI_ADD",
                     "Error" => [{ "number" => "3006", "desc" => "název partnera již existuje" }]
                   })

      expect do
        client.execute!("PARTNERI_ADD", parameters: { typCmd: "ADD" }, data: { "NAZEV" => "Dup" })
      end.to raise_error(PremierApi::DuplicatePartnerError) { |error|
        expect(error.message).to include("existuje")
        expect(error.error_number).to eq(3006)
      }
    end

    it "returns Response on success" do
      stub_premier(response_body: { "Result" => "OK", "CommandIn" => "TEST", "Data" => [] })

      response = client.execute!("TEST")
      expect(response).to be_success
    end
  end

  describe "connection errors" do
    it "raises ConnectionError on network failure" do
      stub_request(:post, "https://premier.test:5000/api/comm").to_timeout

      expect do
        client.execute("SAZBY_DPH")
      end.to raise_error(PremierApi::ConnectionError, /connection failed/)
    end

    it "raises HttpError on non-success HTTP status" do
      stub_request(:post, "https://premier.test:5000/api/comm")
        .to_return(status: 401, body: "Unauthorized")

      expect do
        client.execute("SAZBY_DPH")
      end.to raise_error(PremierApi::HttpError) { |error|
        expect(error.status).to eq(401)
        expect(error.body).to eq("Unauthorized")
      }
    end
  end

  describe "configuration validation" do
    it "raises ConfigurationError when base_url is missing" do
      PremierApi.configuration.base_url = nil

      expect { described_class.new }.to raise_error(PremierApi::ConfigurationError, /base_url/)
    end

    it "raises ConfigurationError when username is missing" do
      PremierApi.configuration.username = nil

      expect { described_class.new }.to raise_error(PremierApi::ConfigurationError, /username/)
    end

    it "raises ConfigurationError when password is missing" do
      PremierApi.configuration.password = nil

      expect { described_class.new }.to raise_error(PremierApi::ConfigurationError, /password/)
    end

    it "raises ConfigurationError when base_url is not an HTTP URL" do
      PremierApi.configuration.base_url = "premier.test:5000"

      expect { described_class.new }.to raise_error(PremierApi::ConfigurationError, /base_url/)
    end

    it "normalizes trailing slashes in base_url" do
      PremierApi.configuration.base_url = "https://premier.test:5000///"

      described_class.new

      expect(PremierApi.configuration.base_url).to eq("https://premier.test:5000")
    end
  end
end
