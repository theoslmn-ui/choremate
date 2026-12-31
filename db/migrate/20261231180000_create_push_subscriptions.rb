class CreatePushSubscriptions < ActiveRecord::Migration[8.0]
  def change
    create_table :push_subscriptions do |t|
      t.integer :user_id
      t.text :endpoint
      t.string :p256dh_key
      t.string :auth_key

      t.timestamps
    end

    # A phone belongs to one person at a time: whoever turned notifications on last.
    add_index(:push_subscriptions, :endpoint, unique: true)
  end
end
