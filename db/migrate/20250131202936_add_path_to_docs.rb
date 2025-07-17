class AddPathToDocs < ActiveRecord::Migration[8.0]
  def change
    add_column :docs, :path, :string
  end
end
