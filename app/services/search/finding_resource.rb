module Search
  class FindingResource
    CONTRACT_KEYS = %w[
      id status first_detected_at last_seen_at resolved_at
      severity cve_id description source asset dependency
    ].freeze

    def self.from_record(finding)
      vulnerability = finding.vulnerability
      dependency = finding.dependency
      asset = finding.asset

      {
        "id" => finding.id,
        "status" => finding.status,
        "first_detected_at" => format_time(finding.first_detected_at),
        "last_seen_at" => format_time(finding.last_seen_at),
        "resolved_at" => format_time(finding.resolved_at),
        "severity" => vulnerability.severity,
        "cve_id" => vulnerability.cve_id,
        "description" => vulnerability.description,
        "source" => vulnerability.source,
        "asset" => {
          "id" => asset.id,
          "name" => asset.name,
          "kind" => asset.kind
        },
        "dependency" => {
          "id" => dependency.id,
          "name" => dependency.name,
          "version" => dependency.version,
          "package_type" => dependency.package_type,
          "purl" => dependency.purl
        }
      }
    end

    def self.from_hit(hit)
      source = hit.respond_to?(:source) ? hit.source : hit
      source = source.stringify_keys if source.respond_to?(:stringify_keys)

      {
        "id" => int(source["finding_id"] || hit.try(:finding_id)),
        "status" => source["status"],
        "first_detected_at" => format_time(source["first_detected_at"]),
        "last_seen_at" => format_time(source["last_seen_at"]),
        "resolved_at" => format_time(source["resolved_at"]),
        "severity" => source["severity"],
        "cve_id" => source["cve_id"],
        "description" => source["description"],
        "source" => source["source"],
        "asset" => {
          "id" => int(source["asset_id"]),
          "name" => source["asset_name"],
          "kind" => source["asset_kind"]
        },
        "dependency" => {
          "id" => int(source["dependency_id"]),
          "name" => source["package_name"],
          "version" => source["package_version"],
          "package_type" => source["package_type"],
          "purl" => source["purl"]
        }
      }
    end

    def self.format_time(value)
      return nil if value.blank?

      case value
      when Time, ActiveSupport::TimeWithZone, DateTime
        value.utc.iso8601
      else
        value
      end
    end

    def self.int(value)
      return nil if value.blank?

      Integer(value)
    rescue ArgumentError, TypeError
      value
    end
  end
end
