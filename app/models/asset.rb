class Asset < ApplicationRecord
  enum :kind, { repo: "repo", service: "service", host: "host" },
       default: :service, validate: true, raise_on_invalid_values: false

  has_many :dependencies, dependent: :destroy
  has_many :outgoing_calls, class_name: "AssetCall", foreign_key: :caller_id, inverse_of: :caller
  has_many :incoming_calls, class_name: "AssetCall", foreign_key: :callee_id, inverse_of: :callee
  has_many :callees, through: :outgoing_calls, source: :callee
  has_many :callers, through: :incoming_calls, source: :caller

  validates :name, presence: true, uniqueness: true
  validates :kind, presence: true
end
