# B4 replaces this with a real Devise JWT. Until then the header is ignored
# because ApiAuthenticatable is a no-op.
RSpec.shared_context "api auth" do
  let(:api_headers) do
    {
      "Authorization" => "Bearer pending-b4",
      "CONTENT_TYPE" => "application/json",
      "ACCEPT" => "application/json"
    }
  end
end
