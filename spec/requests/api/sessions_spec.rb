require "swagger_helper"

RSpec.describe "Api::Sessions" do
  path "/api/login" do
    post "Authenticate a user" do
      tags "Authentication"
      consumes "application/json"
      produces "application/json"

      parameter name: :session, in: :body, schema: {
        type: :object,
        properties: {
          session: {
            type: :object,
            properties: {
              email: { type: :string, example: "admin@acme.com" },
              password: { type: :string, example: "password123" },
              subdomain: { type: :string, example: "acme" }
            },
            required: %w[email password subdomain]
          }
        }
      }

      let(:company) { TenantHelper.test_company }

      response "200", "successful login" do
        let(:session) do
          { session: { email: "test-admin@test.com", password: "password123", subdomain: company.subdomain } }
        end

        run_test! do |response|
          data = JSON.parse(response.body)
          expect(data["token"]).to be_present
          expect(data["user"]["email"]).to eq("test-admin@test.com")
          expect(data["company"]["subdomain"]).to eq(company.subdomain)
        end
      end

      response "401", "invalid credentials" do
        let(:session) do
          { session: { email: "test-admin@test.com", password: "wrong", subdomain: company.subdomain } }
        end

        run_test! do |response|
          data = JSON.parse(response.body)
          expect(data["error"]).to eq("Invalid email or password")
        end
      end

      response "401", "unknown company" do
        let(:session) do
          { session: { email: "test@test.com", password: "pass", subdomain: "nonexistent" } }
        end

        run_test! do |response|
          data = JSON.parse(response.body)
          expect(data["error"]).to eq("Company not found")
        end
      end
    end
  end
end
