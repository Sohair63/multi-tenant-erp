require "rails_helper"

RSpec.describe Product, :tenant do
  describe "validations" do
    subject { build(:product) }

    it { is_expected.to be_valid }

    it "requires name" do
      subject.name = nil
      expect(subject).not_to be_valid
    end

    it "requires sku" do
      subject.sku = nil
      expect(subject).not_to be_valid
    end

    it "requires unique sku" do
      create(:product, sku: "DUPE-001")
      subject.sku = "DUPE-001"
      expect(subject).not_to be_valid
    end

    it "requires price >= 0" do
      subject.price = -1
      expect(subject).not_to be_valid
    end
  end

  describe ".master_catalog" do
    it "returns only products without a shop" do
      master = create(:product, shop: nil)
      shop = create(:shop)
      shop_product = create(:product, shop: shop)

      expect(described_class.master_catalog).to include(master)
      expect(described_class.master_catalog).not_to include(shop_product)
    end
  end

  describe ".for_shop" do
    it "returns master and shop-specific products but not other shops" do
      shop = create(:shop)
      other_shop = create(:shop)
      master = create(:product, shop: nil)
      shop_product = create(:product, shop: shop)
      other_product = create(:product, shop: other_shop)

      result = described_class.for_shop(shop)
      expect(result).to include(master, shop_product)
      expect(result).not_to include(other_product)
    end
  end
end
