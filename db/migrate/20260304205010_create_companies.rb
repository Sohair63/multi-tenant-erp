class CreateCompanies < ActiveRecord::Migration[8.0]
  def change
    create_table :companies do |t|
      t.string :name, null: false
      t.string :subdomain, null: false
      t.string :database_name, null: false
      t.boolean :active, default: true, null: false

      t.timestamps
    end
    add_index :companies, :subdomain, unique: true
    add_index :companies, :database_name, unique: true
  end
end
