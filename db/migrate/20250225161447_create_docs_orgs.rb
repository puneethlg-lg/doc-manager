class CreateDocsOrgs < ActiveRecord::Migration[8.0]
  def change
    create_table :docs_orgs do |t|
      t.integer :doc_id
      t.integer :org_id
      t.timestamps
    end
  end
end
