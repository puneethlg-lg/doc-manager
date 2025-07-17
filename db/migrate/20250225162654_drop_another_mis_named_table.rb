class DropAnotherMisNamedTable < ActiveRecord::Migration[8.0]
  def change
    drop_table :users_orgs
  end
end
