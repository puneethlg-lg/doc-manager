class Org < ApplicationRecord
  has_and_belongs_to_many :docs
  has_and_belongs_to_many :users

  def metadata_fields
    return [] unless metadata_template

    template = YAML.load(metadata_template)

    return [] unless template.respond_to? :keys

    template.keys
  end
end
