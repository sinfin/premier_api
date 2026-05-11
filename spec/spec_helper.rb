# frozen_string_literal: true

require "webmock/rspec"
require "premier_api"

RSpec.configure do |config|
  config.before(:each) do
    PremierApi.configure do |c|
      c.base_url = "https://premier.test:5000"
      c.username = "test_user"
      c.password = "test_pass"
      c.id_uj    = "1"
    end
  end

  config.after(:each) do
    PremierApi.reset!
  end
end

# Stub helper: register a Premier API stub for /api/comm
def stub_premier(response_body:, request_body_pattern: nil, status: 200)
  stub = stub_request(:post, "https://premier.test:5000/api/comm")
  stub = stub.with(body: request_body_pattern) if request_body_pattern
  stub.to_return(
    status: status,
    body: response_body.to_json,
    headers: { "Content-Type" => "application/json" }
  )
end
