class Dependency < ApplicationRecord
  belongs_to :asset
  has_many :findings
  has_many :vulnerabilities, through: :findings

  validates :asset_id, uniqueness: { scope: %i[name version package_type] }
end
