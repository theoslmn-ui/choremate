class CreateChores < ActiveRecord::Migration[8.1]
  def change
    create_table :chores do |t|
      t.integer :household_id
      t.string :name
      t.text :description
      t.string :schedule_type
      t.integer :times_per_period
      t.string :period
      t.date :next_due_on
      t.integer :current_assignee_id
      t.datetime :flagged_at
      t.integer :flagged_by_id
      t.datetime :due_soon_reminded_at
      t.datetime :overdue_reminded_at

      t.timestamps
    end
  end
end
