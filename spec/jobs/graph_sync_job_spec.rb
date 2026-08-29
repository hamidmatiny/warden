require "rails_helper"

RSpec.describe GraphSyncJob, type: :job do
  it "is no longer a no-op: perform calls Graph::Sync" do
    sync = instance_double(Graph::Sync, call: true)
    allow(Graph::Sync).to receive(:new).with(asset_id: 42).and_return(sync)

    described_class.perform_now(42)

    expect(Graph::Sync).to have_received(:new).with(asset_id: 42)
    expect(sync).to have_received(:call)
  end

  it "runs on the graph queue" do
    expect(described_class.new.queue_name).to eq("graph")
  end
end
