# This file should ensure the existence of records required to run the application in every environment (production,
# development, test). The code here should be idempotent so that it can be executed at any point in every environment.
# The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).
#
# Example:
#
#   ["Action", "Comedy", "Drama", "Horror"].each do |genre_name|
#     MovieGenre.find_or_create_by!(name: genre_name)
#   end

# create sample customer records
puts "creating customer records"
customers = [
  { customer_number: 'JCPEN', active: true },
  { customer_number: 'CQSOU', active: true },
  { customer_number: 'ADVAN', active: true }
]

customers.each do |attrs|
  Customer.find_or_create_by(customer_number: attrs[:customer_number]) do |customer|
    customer.active = attrs[:active]
  end
end

config_path = Rails.root.join "config"

metadata_templates = YAML.load_file(config_path.join("metadata_templates.yml").to_s)


orgs = metadata_templates.keys

orgs.each do |org|
  Org.create!(name: org,
              metadata_template: metadata_templates[org]["metadata"].to_yaml) unless Org.where(name: org).present?
end

# Create default test user
user = User.where(name: "testuser")
if !user.present?
  User.create!(name: "testuser", vfi_track_id: 1)
  user = User.where(name: "testuser").last
  org = Org.where(name: orgs.first)
  user.orgs << org
end

User.find_or_create_by!(name: 'sftp') do | sftp |
  sftp.api_key = SecureRandom.hex(32)
end

# create system user
User.find_or_create_by!(name: 'system')

# create default document types
document_types = [
  { name: 'Entry Packet' }
]

document_types.each do |attrs|
  DocumentType.find_or_create_by(name: attrs[:name]) do |document_type|
    document_type.name = attrs[:name]
  end
end