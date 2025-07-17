class AddColumnsToDocs < ActiveRecord::Migration[8.0]
  def change
    add_column :docs, :broker_reference, :string
    add_column :docs, :customer_id, :integer
    change_column_default :docs, :metadata, from: nil, to: {}

    add_index :docs, :broker_reference
    add_index :docs, :customer_id
  end
end
