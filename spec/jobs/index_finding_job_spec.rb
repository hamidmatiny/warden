require "rails_helper"

RSpec.describe IndexFindingJob, type: :job do
  let(:client) { instance_double(Search::Client) }

  before do
    allow(Search::Client).to receive(:instance).and_return(client)
    allow(Search::IndexMapping).to receive(:ensure!)
    allow(client).to receive(:index_document)
    allow(client).to receive(:delete_document)
  end

  it "is queued on search" do
    expect(described_class.queue_name).to eq("search")
  end

  it "upserts an Elasticsearch document for an existing finding" do
    finding = create(:finding)

    described_class.perform_now(finding.id)

    expect(Search::IndexMapping).to have_received(:ensure!)
    expect(client).to have_received(:index_document).with(
      Search::IndexMapping.index_name,
      finding.id,
      a_hash_including(
        finding_id: finding.id.to_s,
        status: finding.status,
        cve_id: finding.cve_id,
        asset_id: finding.asset.id.to_s
      )
    )
    expect(client).not_to have_received(:delete_document)
  end

  it "deletes the Elasticsearch document when the finding is gone" do
    described_class.perform_now(4_042)

    expect(client).to have_received(:delete_document).with(Search::IndexMapping.index_name, 4_042)
    expect(client).not_to have_received(:index_document)
  end
end
