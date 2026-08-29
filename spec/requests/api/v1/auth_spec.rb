require "rails_helper"

RSpec.describe "API v1 auth", type: :request do
  let(:json_headers) do
    { "CONTENT_TYPE" => "application/json", "ACCEPT" => "application/json" }
  end

  describe "POST /api/v1/auth/register" do
    it "returns 201 with email, token, and an Authorization header" do
      post "/api/v1/auth/register",
           params: { user: { email: "op@example.com", password: "password123" } },
           as: :json

      expect(response).to have_http_status(:created)
      expect(response.parsed_body).to eq(
        "data" => { "email" => "op@example.com", "token" => response.parsed_body.dig("data", "token") }
      )
      expect(response.parsed_body.dig("data", "token")).to be_present
      expect(response.headers["Authorization"]).to eq("Bearer #{response.parsed_body.dig("data", "token")}")
      expect(User.find_by(email: "op@example.com")).to be_present
    end

    it "returns 422 validation_failed when the email is already taken" do
      create(:user, email: "op@example.com", password: "password123")

      post "/api/v1/auth/register",
           params: { user: { email: "op@example.com", password: "password123" } },
           as: :json

      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.parsed_body["error"]).to include(
        "code" => "validation_failed"
      )
      expect(response.parsed_body.dig("error", "message")).to be_present
    end

    it "returns 422 validation_failed when password is missing" do
      post "/api/v1/auth/register",
           params: { user: { email: "op@example.com" } },
           as: :json

      expect(response).to have_http_status(:unprocessable_entity)
      expect(response.parsed_body["error"]).to include("code" => "validation_failed")
    end
  end

  describe "POST /api/v1/auth/login" do
    before do
      create(:user, email: "op@example.com", password: "password123")
    end

    it "returns 200 with email, token, and an Authorization header" do
      post "/api/v1/auth/login",
           params: { user: { email: "op@example.com", password: "password123" } },
           as: :json

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body.dig("data", "email")).to eq("op@example.com")
      expect(response.parsed_body.dig("data", "token")).to be_present
      expect(response.headers["Authorization"]).to eq("Bearer #{response.parsed_body.dig("data", "token")}")
    end

    it "returns 401 unauthorized when the password is wrong" do
      post "/api/v1/auth/login",
           params: { user: { email: "op@example.com", password: "wrong-password" } },
           as: :json

      expect(response).to have_http_status(:unauthorized)
      expect(response.parsed_body["error"]).to eq(
        "code" => "unauthorized",
        "message" => "Invalid email or password"
      )
    end

    it "returns 401 unauthorized when the email is unknown" do
      post "/api/v1/auth/login",
           params: { user: { email: "nobody@example.com", password: "password123" } },
           as: :json

      expect(response).to have_http_status(:unauthorized)
      expect(response.parsed_body["error"]).to include("code" => "unauthorized")
    end
  end

  describe "GET /api/v1/auth/me" do
    it "returns 401 unauthorized without a Bearer token" do
      get "/api/v1/auth/me", headers: json_headers

      expect(response).to have_http_status(:unauthorized)
      expect(response.parsed_body["error"]).to include("code" => "unauthorized")
    end

    it "returns 401 unauthorized with a junk Bearer token" do
      get "/api/v1/auth/me",
          headers: json_headers.merge("Authorization" => "Bearer not-a-jwt")

      expect(response).to have_http_status(:unauthorized)
      expect(response.parsed_body["error"]).to include(
        "code" => "unauthorized",
        "message" => "Invalid or expired token"
      )
    end

    context "with a signed JWT" do
      include_context "api auth"

      it "returns 200 for the authenticated user" do
        get "/api/v1/auth/me", headers: api_headers

        expect(response).to have_http_status(:ok)
        expect(response.parsed_body).to eq("data" => { "email" => "op@example.com" })
      end
    end

    it "accepts a token issued by register" do
      post "/api/v1/auth/register",
           params: { user: { email: "op@example.com", password: "password123" } },
           as: :json
      token = response.parsed_body.dig("data", "token")

      get "/api/v1/auth/me",
          headers: json_headers.merge("Authorization" => "Bearer #{token}")

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body).to eq("data" => { "email" => "op@example.com" })
    end
  end
end
