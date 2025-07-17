class CreateUserOrgs < ActiveRecord::Migration[8.0]
  def change
    create_table :user_orgs do |t|
      t.integer :org_id
      t.integer :user_id
      t.timestamps
    end
  end
end
