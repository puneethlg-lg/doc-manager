class CreateUsersOrgs < ActiveRecord::Migration[8.0]
  def change
    create_table :users_orgs do |t|
      t.integer :user_id
      t.integer :org_id
      t.timestamps
    end
  end
end
