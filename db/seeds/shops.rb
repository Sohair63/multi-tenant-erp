# frozen_string_literal: true

company = Tenant.current

puts "  Seeding shops..."

Shop.find_or_create_by!(name: "#{company.name} - Main Store") do |s|
  s.address = "123 Main Street"
  s.phone = "555-0100"
end

Shop.find_or_create_by!(name: "#{company.name} - Branch") do |s|
  s.address = "456 Branch Avenue"
  s.phone = "555-0200"
end

puts "  Created #{Shop.count} shops"
