# Shared by other agents' request specs:
#   include_context "api auth"
#   get "/api/v1/findings", headers: api_headers
RSpec.shared_context "api auth" do
  let(:api_user) { create(:user, email: "op@example.com", password: "password123") }

  let(:api_token) { api_user.generate_jwt }

  let(:api_headers) do
    {
      "Authorization" => "Bearer #{api_token}",
      "CONTENT_TYPE" => "application/json",
      "ACCEPT" => "application/json"
    }
  end
end
