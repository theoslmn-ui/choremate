class CreateChoreSteps < ActiveRecord::Migration[8.1]
  def change
    create_table :chore_steps do |t|
      t.integer :chore_id
      t.integer :position
      t.string :title
      t.boolean :checked

      t.timestamps
    end
  end
end
