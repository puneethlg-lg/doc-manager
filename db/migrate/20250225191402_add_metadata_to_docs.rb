class AddMetadataToDocs < ActiveRecord::Migration[8.0]
  def change
    add_column :docs, :metadata, :jsonb
  end
end
