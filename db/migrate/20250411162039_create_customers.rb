class CreateCustomers < ActiveRecord::Migration[8.0]
  def change
    create_table :customers do |t|
      t.string    :customer_number
      t.boolean   :active, default: true
      t.index     :customer_number

      t.timestamps
    end
  end
end
