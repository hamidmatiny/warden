module Ingest
  class GrypeScan
    class ValidationError < StandardError; end

    KIND_BY_SOURCE_TYPE = {
      "image" => "host",
      "directory" => "repo",
      "code" => "repo"
    }.freeze

    SEVERITIES = %w[critical high medium low negligible unknown].freeze

    def self.call(payload)
      new(payload).call
    end

    def initialize(payload)
      @payload = normalize(payload)
    end

    def call
      validate_payload!
      matches.each { |match| validate_match!(match) }

      now = Time.current
      findings_created = 0
      findings_updated = 0
      dependency_ids = []
      vulnerability_ids = []
      finding_ids = []
      asset = nil

      ActiveRecord::Base.transaction do
        asset = find_or_create_asset!

        matches.each do |match|
          dependency = find_or_create_dependency!(asset, match[:artifact])
          vulnerability = find_or_create_vulnerability!(match[:vulnerability])
          finding, created = upsert_finding!(dependency, vulnerability, now)

          dependency_ids << dependency.id
          vulnerability_ids << vulnerability.id
          finding_ids << finding.id
          if created
            findings_created += 1
          else
            findings_updated += 1
          end
        end
      end

      finding_ids.each { |id| IndexFindingJob.perform_later(id) }
      GraphSyncJob.perform_later(asset.id)

      {
        "asset" => {
          "id" => asset.id,
          "name" => asset.name,
          "kind" => asset.kind
        },
        "ingested" => {
          "dependencies" => dependency_ids.uniq.size,
          "vulnerabilities" => vulnerability_ids.uniq.size,
          "findings_created" => findings_created,
          "findings_updated" => findings_updated
        }
      }
    rescue ActiveRecord::RecordInvalid => e
      raise ValidationError, e.record.errors.full_messages.to_sentence
    end

    private

    def normalize(payload)
      hash =
        case payload
        when ActionController::Parameters
          payload.to_unsafe_h
        when Hash
          payload
        else
          raise ValidationError, "scan payload must be an object"
        end

      hash.deep_stringify_keys.with_indifferent_access
    end

    def source
      src = @payload[:source]
      src.is_a?(Hash) ? src : {}
    end

    def matches
      @payload[:matches]
    end

    def validate_payload!
      raise ValidationError, "source.target is required" if source[:target].blank?
      raise ValidationError, "matches is required" unless @payload.key?(:matches)
      raise ValidationError, "matches must be an array" unless matches.is_a?(Array)
    end

    def validate_match!(match)
      raise ValidationError, "each match must be an object" unless match.is_a?(Hash)

      vulnerability = match[:vulnerability]
      artifact = match[:artifact]
      raise ValidationError, "vulnerability.id is required" if !vulnerability.is_a?(Hash) || vulnerability[:id].blank?
      raise ValidationError, "vulnerability.severity is required" if vulnerability[:severity].blank?
      raise ValidationError, "artifact.name is required" if !artifact.is_a?(Hash) || artifact[:name].blank?
      raise ValidationError, "artifact.version is required" if artifact[:version].blank?
    end

    def find_or_create_asset!
      Asset.find_or_create_by!(name: source[:target].to_s) do |asset|
        asset.kind = KIND_BY_SOURCE_TYPE.fetch(source[:type].to_s, "service")
      end
    end

    def find_or_create_dependency!(asset, artifact)
      Dependency.find_or_create_by!(
        asset: asset,
        name: artifact[:name].to_s,
        version: artifact[:version].to_s,
        package_type: artifact[:type].presence || "unknown"
      ) do |dependency|
        dependency.purl = artifact[:purl]
        dependency.language = artifact[:language]
      end
    end

    def find_or_create_vulnerability!(vulnerability)
      severity = normalize_severity(vulnerability[:severity])
      unless SEVERITIES.include?(severity)
        raise ValidationError, "vulnerability.severity is invalid"
      end

      Vulnerability.find_or_create_by!(cve_id: vulnerability[:id].to_s) do |record|
        record.severity = severity
        record.description = vulnerability[:description]
        record.source = vulnerability[:dataSource]
      end
    end

    def upsert_finding!(dependency, vulnerability, now)
      finding = Finding.find_or_initialize_by(dependency: dependency, vulnerability: vulnerability)
      created = finding.new_record?

      if created
        finding.status = :open
        finding.first_detected_at = now
        finding.last_seen_at = now
      else
        finding.last_seen_at = now
      end

      finding.save!
      [finding, created]
    end

    def normalize_severity(value)
      value.to_s.downcase
    end
  end
end
