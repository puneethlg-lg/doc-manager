class User < ApplicationRecord
  has_and_belongs_to_many :orgs

  validates :name, presence: true, uniqueness: true
  validates :admin, inclusion: { in: [true, false] }

  def default_org
    orgs.first
  end

  def self.system
    find_by(name: "system")
  end
end
