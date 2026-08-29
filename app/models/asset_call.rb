class AssetCall < ApplicationRecord
  belongs_to :caller, class_name: "Asset", inverse_of: :outgoing_calls
  belongs_to :callee, class_name: "Asset", inverse_of: :incoming_calls

  validates :caller_id, uniqueness: { scope: :callee_id }
  validate :caller_is_not_callee

  private

  def caller_is_not_callee
    return if caller_id.blank? || callee_id.blank?
    return unless caller_id == callee_id

    errors.add(:callee_id, "cannot be the same as caller")
  end
end
