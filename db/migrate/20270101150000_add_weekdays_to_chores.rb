class AddWeekdaysToChores < ActiveRecord::Migration[8.0]
  def change
    # The days a weekly chore falls on, e.g. [2, 5] for Tuesday and Friday (Sunday is 0).
    # Empty = the same day of the week as when it was first due.
    add_column(:chores, :weekdays, :integer, :array => true, :default => [], :null => false)
  end
end
