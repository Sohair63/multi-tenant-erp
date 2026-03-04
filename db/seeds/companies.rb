# frozen_string_literal: true

puts "=== Seeding Companies ==="

companies_data = [
  { name: "Acme Corporation", subdomain: "acme", database_name: "tenant_acme_#{Rails.env}" },
  { name: "Globex Industries", subdomain: "globex", database_name: "tenant_globex_#{Rails.env}" }
]

companies_data.each do |attrs|
  Company.find_or_create_by!(subdomain: attrs[:subdomain]) do |c|
    c.name = attrs[:name]
    c.database_name = attrs[:database_name]
  end
end

puts "Created #{Company.count} companies"
