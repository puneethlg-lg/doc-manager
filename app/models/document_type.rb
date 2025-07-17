class DocumentType < ApplicationRecord
  validates :name, presence: true, uniqueness: true
end
