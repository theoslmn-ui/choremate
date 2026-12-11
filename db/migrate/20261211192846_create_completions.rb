class CreateCompletions < ActiveRecord::Migration[8.1]
  def change
    create_table :completions do |t|
      t.integer :chore_id
      t.integer :user_id
      t.datetime :completed_at

      t.timestamps
    end
  end
end
