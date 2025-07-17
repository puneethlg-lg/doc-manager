class DropMisNamedJoinTables < ActiveRecord::Migration[8.0]
  def change
    drop_table :doc_orgs
    drop_table :user_orgs
  end
end
