class CreateDocOrgs < ActiveRecord::Migration[8.0]
  def change
    create_table :doc_orgs do |t|
      t.timestamps
      t.integer :doc_id
      t.integer :org_id
    end
  end
end
