# Local demo data. Grype-schema fixture uses public CVE IDs (OSV/NVD).
# Not a raw `grype` CLI dump. Idempotent: safe to re-run.

operator = User.find_or_initialize_by(email: "op@example.com")
if operator.new_record?
  operator.password = "password123"
  operator.save!
end

payload = JSON.parse(
  Rails.root.join("spec/fixtures/files/grype/payments_api.json").read
)
Ingest::GrypeScan.call(payload)

payments = Asset.find_by!(name: "payments-api")
checkout = Asset.find_or_create_by!(name: "checkout-web") { |asset| asset.kind = :service }
gateway = Asset.find_or_create_by!(name: "edge-gateway") { |asset| asset.kind = :service }

AssetCall.find_or_create_by!(caller: checkout, callee: payments)
AssetCall.find_or_create_by!(caller: gateway, callee: checkout)

# Ingest enqueues jobs; run them inline so a fresh compose demo is searchable
# and has a graph even before Sidekiq drains the queue.
Asset.find_each do |asset|
  GraphSyncJob.perform_now(asset.id)
rescue StandardError => e
  warn "[seed] GraphSyncJob skipped for asset #{asset.id}: #{e.class}: #{e.message}"
end

Finding.find_each do |finding|
  IndexFindingJob.perform_now(finding.id)
rescue StandardError => e
  warn "[seed] IndexFindingJob skipped for finding #{finding.id}: #{e.class}: #{e.message}"
end

puts "Seeded operator op@example.com / password123 (local demo only)."
puts "Assets: #{Asset.order(:name).pluck(:name).join(', ')}"
puts "Findings: #{Finding.count}"
