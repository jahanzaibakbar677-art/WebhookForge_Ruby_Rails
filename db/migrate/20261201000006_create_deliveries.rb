class CreateDeliveries < ActiveRecord::Migration[7.1]
  def change
    create_table :deliveries, id: :uuid do |t|
      t.references :event, null: false, foreign_key: true, type: :uuid
      t.references :endpoint, null: false, foreign_key: true, type: :uuid
      t.integer :status, null: false, default: 0
      t.integer :attempt_count, null: false, default: 0
      t.integer :response_code
      t.text :response_body
      t.integer :duration_ms

      t.timestamps
    end

    add_index :deliveries, :status
    # Prevents the same event from ever being delivered to the same
    # endpoint more than once at the database level, independent of any
    # application-level duplicate-job guard.
    add_index :deliveries, %i[event_id endpoint_id], unique: true, name: "index_deliveries_on_event_and_endpoint"
  end
end
