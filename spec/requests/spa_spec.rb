require "rails_helper"

RSpec.describe "SPA shell", type: :request do
  let(:index) { Rails.public_path.join("spa/index.html") }

  around do |example|
    index.dirname.mkpath
    previous = index.file? ? index.read : nil
    index.write("<!doctype html><title>Warden SPA</title><div id=\"app\"></div>\n")
    example.run
  ensure
    if previous
      index.write(previous)
    elsif index.file?
      index.delete
    end
  end

  it "serves the Vue shell at /" do
    get "/"

    expect(response).to have_http_status(:ok)
    expect(response.media_type).to eq("text/html")
    expect(response.body).to include("Warden SPA")
  end

  it "serves the same shell for a Vue Router path" do
    get "/findings"

    expect(response).to have_http_status(:ok)
    expect(response.body).to include("Warden SPA")
  end

  it "does not capture /api/*" do
    get "/api/v1/findings"

    expect(response).to have_http_status(:unauthorized)
    expect(response.media_type).to eq("application/json")
  end

  [
    { "HTTP_ACCEPT" => "*/*" },
    { "HTTP_ACCEPT" => "application/json" },
    { "HTTP_ACCEPT" => "text/html" },
    { "HTTP_ACCEPT" => "", "HTTP_USER_AGENT" => "" }
  ].each do |headers|
    it "returns the shell for #{headers.inspect}" do
      get "/", headers: headers

      expect(response).to have_http_status(:ok)
      expect(response.media_type).to eq("text/html")
      expect(response.body).to include("Warden SPA")
    end
  end
end

