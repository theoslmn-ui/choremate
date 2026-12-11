class ChangeChoreScheduleAndReminders < ActiveRecord::Migration[8.0]
  def change
    # "Every 2 weeks" instead of "2 times a week", like a calendar's repeat setting.
    rename_column(:chores, :times_per_period, :repeat_every)

    # How many days before the due date to send the first reminder (0 = on the day).
    # Blank means don't remind.
    add_column(:chores, :remind_days_before, :integer, default: 1)

    # Once a chore is overdue, how many days between reminders. Blank means don't remind.
    add_column(:chores, :overdue_remind_every_days, :integer, default: 1)
  end
end
