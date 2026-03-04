require "rails_helper"

RSpec.describe ProductCsvImporter, :tenant do
  let(:csv_path) { Rails.root.join("tmp/test_products.csv") }

  before do
    File.write(csv_path, <<~CSV)
      sku,name,description,price
      TEST-IMP-001,Test Widget,A test widget,19.99
      TEST-IMP-002,Test Gadget,A test gadget,29.99
    CSV
  end

  after { File.delete(csv_path) if File.exist?(csv_path) }

  describe "#call" do
    it "creates new products from CSV" do
      results = described_class.new(csv_path.to_s).call

      expect(results[:created]).to eq(2)
      expect(results[:updated]).to eq(0)
      expect(Product.find_by(sku: "TEST-IMP-001").name).to eq("Test Widget")
      expect(Product.find_by(sku: "TEST-IMP-002").name).to eq("Test Gadget")
    end

    it "updates existing products" do
      create(:product, sku: "TEST-IMP-001", name: "Old Name", price: 5.00)

      results = described_class.new(csv_path.to_s).call

      expect(results[:created]).to eq(1)
      expect(results[:updated]).to eq(1)

      product = Product.find_by(sku: "TEST-IMP-001")
      expect(product.name).to eq("Test Widget")
      expect(product.price).to eq(19.99)
    end

    it "raises error for missing file" do
      expect {
        described_class.new("/nonexistent.csv").call
      }.to raise_error(ProductCsvImporter::ImportError, /not found/)
    end
  end
end
