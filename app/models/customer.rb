class Customer < ApplicationRecord
  scope :active, -> { where(active: true) }
end
