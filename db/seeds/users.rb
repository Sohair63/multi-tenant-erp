# frozen_string_literal: true

company = Tenant.current

puts "  Seeding users..."

User.find_or_create_by!(email: "admin@#{company.subdomain}.com") do |u|
  u.name = "Admin User"
  u.password = "password123"
  u.role = "admin"
end

User.find_or_create_by!(email: "manager@#{company.subdomain}.com") do |u|
  u.name = "Shop Manager"
  u.password = "password123"
  u.role = "manager"
end

User.find_or_create_by!(email: "staff@#{company.subdomain}.com") do |u|
  u.name = "Staff Member"
  u.password = "password123"
  u.role = "staff"
end

puts "  Created #{User.count} users"
