class CreateEndpoints < ActiveRecord::Migration[7.1]
  def change
    create_table :endpoints, id: :uuid do |t|
      t.references :user, null: false, foreign_key: true, type: :uuid
      t.string :url, null: false
      t.string :signing_secret, null: false
      t.string :subscribed_event_types, array: true, null: false, default: []
      t.boolean :active, null: false, default: true

      t.timestamps
    end

    add_index :endpoints, :user_id
    add_index :endpoints, :subscribed_event_types, using: :gin
  end
end
