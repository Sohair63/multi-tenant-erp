class CreateOrders < ActiveRecord::Migration[8.0]
  def change
    create_table :orders do |t|
      t.references :shop, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true
      t.string :status, null: false, default: "pending"
      t.boolean :reported_to_external, null: false, default: false
      t.datetime :reported_at

      t.timestamps
    end
  end
end
