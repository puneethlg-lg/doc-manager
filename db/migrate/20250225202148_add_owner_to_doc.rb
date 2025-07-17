class AddOwnerToDoc < ActiveRecord::Migration[8.0]
  def change
    add_reference :docs, :user, null: true, foreign_key: true
  end
end
