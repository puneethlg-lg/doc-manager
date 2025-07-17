class CreateDocContentsTable < ActiveRecord::Migration[8.0]
  def change
    create_table :doc_contents do |t|
      t.references :doc, null: false, foreign_key: true

      t.text :full_content, null: false
      t.timestamps
    end
  end
end
