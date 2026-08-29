module Search
  class Document
    def self.from_finding(finding)
      vulnerability = finding.vulnerability
      dependency = finding.dependency
      asset = finding.asset

      {
        finding_id: finding.id.to_s,
        status: finding.status,
        severity: vulnerability.severity,
        cve_id: vulnerability.cve_id,
        asset_id: asset.id.to_s,
        asset_name: asset.name,
        asset_kind: asset.kind,
        package_name: dependency.name,
        package_version: dependency.version,
        description: vulnerability.description,
        source: vulnerability.source,
        first_detected_at: finding.first_detected_at,
        last_seen_at: finding.last_seen_at,
        resolved_at: finding.resolved_at,
        dependency_id: dependency.id.to_s,
        package_type: dependency.package_type,
        purl: dependency.purl
      }
    end
  end
end
