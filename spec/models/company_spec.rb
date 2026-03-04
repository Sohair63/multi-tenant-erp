require "rails_helper"

RSpec.describe Company do
  describe "validations" do
    subject { build(:company) }

    it { is_expected.to be_valid }

    it "requires name" do
      subject.name = nil
      expect(subject).not_to be_valid
    end

    it "requires subdomain" do
      subject.subdomain = nil
      expect(subject).not_to be_valid
    end

    it "requires unique subdomain" do
      create(:company, subdomain: "taken")
      subject.subdomain = "taken"
      expect(subject).not_to be_valid
    end

    it "requires database_name" do
      subject.database_name = nil
      expect(subject).not_to be_valid
    end
  end

  describe ".active" do
    it "returns only active companies" do
      active = create(:company, active: true)
      inactive = create(:company, active: false)

      expect(described_class.active).to include(active)
      expect(described_class.active).not_to include(inactive)
    end
  end
end
