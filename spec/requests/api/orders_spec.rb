require "swagger_helper"

RSpec.describe "Api::Orders" do
  let(:company) { TenantHelper.test_company }

  let(:test_user) do
    Tenant.switch(company) { User.find_by!(email: "test-admin@test.com") }
  end

  let(:token) { JsonWebToken.encode(user_id: test_user.id, company_id: company.id) }
  let(:Authorization) { "Bearer #{token}" } # rubocop:disable RSpec/VariableName

  path "/api/orders" do
    get "List orders" do
      tags "Orders"
      produces "application/json"
      security [bearer_auth: []]

      response "200", "returns orders list" do
        run_test! do |response|
          body = JSON.parse(response.body)
          expect(body).to include("data", "pagination")
          expect(body["data"]).to be_an(Array)
          expect(body["data"]).not_to be_empty
          expect(body["data"].first).to include("id", "status", "total_amount")
        end
      end

      response "401", "unauthorized without token" do
        let(:Authorization) { "" } # rubocop:disable RSpec/VariableName

        run_test!
      end
    end

    post "Create an order" do
      tags "Orders"
      consumes "application/json"
      produces "application/json"
      security [bearer_auth: []]

      parameter name: :order, in: :body, schema: {
        type: :object,
        properties: {
          order: {
            type: :object,
            properties: {
              shop_id: { type: :integer },
              items: {
                type: :array,
                items: {
                  type: :object,
                  properties: {
                    product_id: { type: :integer },
                    quantity: { type: :integer }
                  }
                }
              }
            },
            required: %w[shop_id items]
          }
        }
      }

      response "201", "order created" do
        let(:order) do
          Tenant.switch(company) do
            shop = Shop.first
            product = Product.first
            { order: { shop_id: shop.id, items: [{ product_id: product.id, quantity: 3 }] } }
          end
        end

        run_test! do |response|
          data = JSON.parse(response.body)
          expect(data["status"]).to eq("pending")
          expect(data["items"].length).to eq(1)
        end
      end
    end
  end
end
