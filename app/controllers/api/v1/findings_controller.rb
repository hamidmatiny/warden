module Api
  module V1
    class FindingsController < Api::V1::BaseController
      rescue_from ActiveRecord::RecordNotFound, with: :not_found
      rescue_from ActionController::ParameterMissing, with: :validation_failed

      def index
        result = Search::FindingsQuery.new(search_params).call
        records = records_by_ids(result.finding_ids)

        data = result.hits.map do |hit|
          record = records[hit.finding_id]
          if record
            Search::FindingResource.from_record(record)
          else
            Search::FindingResource.from_hit(hit)
          end
        end

        render json: {
          data: data,
          meta: { total: result.total, page: result.page, per_page: result.per_page }
        }
      end

      def show
        render json: { data: Search::FindingResource.from_record(finding) }
      end

      def update
        status = finding_params[:status]
        if status.blank?
          return render json: {
            error: { code: "validation_failed", message: "status is required" }
          }, status: :unprocessable_entity
        end

        finding.status = status
        apply_resolved_at(finding)

        if finding.save
          IndexFindingJob.perform_later(finding.id)
          render json: { data: Search::FindingResource.from_record(finding) }
        else
          render json: {
            error: {
              code: "validation_failed",
              message: finding.errors.full_messages.to_sentence.presence || "status is invalid"
            }
          }, status: :unprocessable_entity
        end
      end

      private

      def finding
        @finding ||= Finding.includes(:vulnerability, dependency: :asset).find(params[:id])
      end

      def search_params
        params.permit(:severity, :status, :asset_id, :cve_id, :q, :page, :per_page)
      end

      def finding_params
        params.require(:finding).permit(:status)
      end

      def apply_resolved_at(record)
        if record.remediated? || record.accepted_risk?
          record.resolved_at = Time.current
        elsif record.open?
          record.resolved_at = nil
        end
      end

      def records_by_ids(ids)
        return {} if ids.blank?

        Finding.includes(:vulnerability, dependency: :asset).where(id: ids).index_by(&:id)
      end

      def not_found
        render json: { error: { code: "not_found", message: "Finding not found" } }, status: :not_found
      end

      def validation_failed(exception)
        render json: {
          error: { code: "validation_failed", message: exception.message }
        }, status: :unprocessable_entity
      end
    end
  end
end
