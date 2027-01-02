class SeparateNeedsDoingFromFlags < ActiveRecord::Migration[8.0]
  # A "when needed" chore is due the day someone says it needs doing. That used to be saved
  # as a flag, but a flag now means "this is urgent", which any chore that's due can be.
  def up
    add_column(:chores, :needed_at, :datetime)
    add_column(:chores, :needed_by_id, :integer)

    execute(<<~SQL)
      UPDATE chores SET needed_at = flagged_at, needed_by_id = flagged_by_id, flagged_at = NULL, flagged_by_id = NULL
      WHERE schedule_type = 'as_needed' AND flagged_at IS NOT NULL
    SQL
  end

  def down
    execute(<<~SQL)
      UPDATE chores SET flagged_at = needed_at, flagged_by_id = needed_by_id WHERE needed_at IS NOT NULL
    SQL

    remove_column(:chores, :needed_by_id)
    remove_column(:chores, :needed_at)
  end
end
