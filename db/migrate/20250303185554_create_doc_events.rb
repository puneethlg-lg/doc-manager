class CreateDocEvents < ActiveRecord::Migration[8.0]
  def change
    create_table :doc_events do |t|
      t.references :doc, null: false, foreign_key: true

      t.references :actor, null: false, foreign_key: { to_table: :users }
      t.string :action, null: false, index: true
      t.references :record, polymorphic: true, null: true

      t.jsonb :extra, null: false, default: "{}"

      t.datetime :occurred_at, null: false, default: -> { "CURRENT_TIMESTAMP" }
      t.timestamps
    end
  end
end
