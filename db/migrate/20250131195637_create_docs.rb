class CreateDocs < ActiveRecord::Migration[8.0]
  def change
    create_table :docs do |t|
      t.string :name

      t.timestamps
    end
  end
end
