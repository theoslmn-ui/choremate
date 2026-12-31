class AddTurnToCompletions < ActiveRecord::Migration[8.0]
  def change
    # When the chore was due and whose turn it was, to count turns done on time.
    # Blank on chores done before this was added, and due_on is blank for "when needed" chores.
    add_column(:completions, :due_on, :date)
    add_column(:completions, :turn_user_id, :integer)
  end
end
