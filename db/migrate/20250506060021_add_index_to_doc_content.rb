class AddIndexToDocContent < ActiveRecord::Migration[8.0]
  disable_ddl_transaction!

  def change
    add_index :doc_contents,
              "to_tsvector('english', full_content)",
              using: :gin,
              name: :add_index_to_doc_content,
              algorithm: :concurrently
  end
end
