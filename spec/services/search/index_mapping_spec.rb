require "rails_helper"

RSpec.describe Search::IndexMapping do
  let(:client) { instance_double(Search::Client) }

  before do
    allow(Search::Client).to receive(:instance).and_return(client)
  end

  describe ".index_name" do
    it "uses the test suffix in the test environment" do
      expect(described_class.index_name).to eq("warden_findings_test")
    end
  end

  describe ".ensure!" do
    it "creates the index with keyword filters when it is missing" do
      allow(client).to receive(:index_exists?).and_return(false)
      allow(client).to receive(:create_index)

      described_class.ensure!

      expect(client).to have_received(:create_index).with(
        "warden_findings_test",
        mappings: { properties: a_hash_including(
          finding_id: { type: "keyword" },
          status: { type: "keyword" },
          severity: { type: "keyword" },
          cve_id: { type: "keyword" },
          asset_id: { type: "keyword" },
          description: { type: "text" },
          package_name: { type: "text" },
          asset_name: { type: "text" }
        ) }
      )
    end

    it "does not create the index when it already exists" do
      allow(client).to receive(:index_exists?).and_return(true)
      allow(client).to receive(:create_index)

      described_class.ensure!

      expect(client).not_to have_received(:create_index)
    end
  end
end
