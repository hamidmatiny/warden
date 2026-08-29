require "rails_helper"

RSpec.describe Search::FindingsQuery do
  describe "#body" do
    it "includes a bool filter term for severity" do
      body = described_class.new(severity: "critical").body

      expect(body[:query][:bool][:filter]).to include(term: { severity: "critical" })
    end

    it "includes a bool filter term for status" do
      body = described_class.new(status: "open").body

      expect(body[:query][:bool][:filter]).to include(term: { status: "open" })
    end

    it "includes a bool filter term for asset_id" do
      body = described_class.new(asset_id: 12).body

      expect(body[:query][:bool][:filter]).to include(term: { asset_id: "12" })
    end

    it "includes a bool filter term for cve_id" do
      body = described_class.new(cve_id: "CVE-2021-44228").body

      expect(body[:query][:bool][:filter]).to include(term: { cve_id: "CVE-2021-44228" })
    end

    it "includes multi_match on q against description, cve_id, package_name, and asset_name" do
      body = described_class.new(q: "log4j").body

      expect(body[:query][:bool][:must]).to include(
        multi_match: {
          query: "log4j",
          fields: %w[description cve_id package_name asset_name]
        }
      )
    end

    it "sets from and size from page and per_page" do
      body = described_class.new(page: 3, per_page: 10).body

      expect(body[:from]).to eq(20)
      expect(body[:size]).to eq(10)
    end

    it "defaults to page 1 and per_page 25" do
      body = described_class.new.body

      expect(body[:from]).to eq(0)
      expect(body[:size]).to eq(25)
    end

    it "omits filter and must when no criteria are present" do
      body = described_class.new({}).body

      expect(body[:query][:bool]).to eq({})
    end
  end

  describe "#call" do
    it "executes via the Elasticsearch client and never calls Finding.where" do
      client = instance_double(Search::Client, search: { "hits" => { "hits" => [], "total" => { "value" => 0 } } })
      allow(Search::Client).to receive(:instance).and_return(client)
      allow(Search::IndexMapping).to receive(:ensure!)
      allow(Finding).to receive(:where)

      result = described_class.new(severity: "high").call

      expect(Finding).not_to have_received(:where)
      expect(client).to have_received(:search).with(
        Search::IndexMapping.index_name,
        a_hash_including(query: a_hash_including(:bool))
      )
      expect(result.total).to eq(0)
      expect(result.hits).to eq([])
    end
  end
end
