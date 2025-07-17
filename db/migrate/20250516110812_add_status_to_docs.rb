class AddStatusToDocs < ActiveRecord::Migration[8.0]
  def change
    add_column :docs, :status, :string
    add_index :docs, :status
  end
end
