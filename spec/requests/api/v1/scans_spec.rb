require "rails_helper"

RSpec.describe "POST /api/v1/scans/ingest", type: :request do
  include_context "api auth"

  let(:payload) do
    JSON.parse(Rails.root.join("spec/fixtures/files/grype/payments_api.json").read)
  end

  def post_ingest(body)
    post "/api/v1/scans/ingest", params: body.to_json, headers: api_headers
  end

  it "returns 202 with the contract ingest envelope" do
    post_ingest(payload)

    expect(response).to have_http_status(:accepted)
    body = JSON.parse(response.body)
    asset = Asset.find_by!(name: "payments-api")

    expect(body).to eq(
      "data" => {
        "asset" => {
          "id" => asset.id,
          "name" => "payments-api",
          "kind" => "service"
        },
        "ingested" => {
          "dependencies" => 3,
          "vulnerabilities" => 3,
          "findings_created" => 3,
          "findings_updated" => 0
        }
      }
    )
  end

  it "returns 422 when source.target is missing" do
    post_ingest("matches" => payload.fetch("matches"))

    expect(response).to have_http_status(:unprocessable_entity)
    body = JSON.parse(response.body)
    expect(body.dig("error", "code")).to eq("validation_failed")
    expect(body.dig("error", "message")).to match(/source\.target/)
  end

  it "returns 422 when matches is missing" do
    post_ingest("source" => { "target" => "payments-api" })

    expect(response).to have_http_status(:unprocessable_entity)
    body = JSON.parse(response.body)
    expect(body.dig("error", "code")).to eq("validation_failed")
    expect(body.dig("error", "message")).to match(/matches/)
  end
end
