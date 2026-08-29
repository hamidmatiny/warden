class Finding < ApplicationRecord
  enum :status, { open: "open", remediated: "remediated", accepted_risk: "accepted_risk" },
       default: :open, validate: true, raise_on_invalid_values: false

  belongs_to :dependency
  belongs_to :vulnerability

  validates :dependency_id, uniqueness: { scope: :vulnerability_id }

  delegate :asset, to: :dependency
  delegate :cve_id, to: :vulnerability
end
