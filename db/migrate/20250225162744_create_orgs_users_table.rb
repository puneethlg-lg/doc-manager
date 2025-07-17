class CreateOrgsUsersTable < ActiveRecord::Migration[8.0]
  def change
    create_table :orgs_users do |t|
      t.timestamps
      t.integer :org_id
      t.integer :user_id
    end
  end
end
