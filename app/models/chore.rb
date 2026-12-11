# == Schema Information
#
# Table name: chores
#
#  id                   :bigint           not null, primary key
#  description          :text
#  due_soon_reminded_at :datetime
#  flagged_at           :datetime
#  name                 :string
#  next_due_on          :date
#  overdue_reminded_at  :datetime
#  period               :string
#  schedule_type        :string
#  times_per_period     :integer
#  created_at           :datetime         not null
#  updated_at           :datetime         not null
#  current_assignee_id  :integer
#  flagged_by_id        :integer
#  household_id         :integer
#
class Chore < ApplicationRecord
  validates(:name, presence: true)
  validates(:schedule_type, inclusion: { in: ["scheduled", "as_needed"] })
  validates(:period, inclusion: { in: ["day", "week", "month"] }, allow_blank: true)
  validates(:times_per_period, numericality: { only_integer: true, greater_than: 0 }, allow_blank: true)

  belongs_to(:household, class_name: "Household", foreign_key: "household_id")
  belongs_to(:current_assignee, class_name: "User", foreign_key: "current_assignee_id", optional: true)
  belongs_to(:flagged_by, class_name: "User", foreign_key: "flagged_by_id", optional: true)
  has_many(:chore_steps, class_name: "ChoreStep", foreign_key: "chore_id", dependent: :destroy)
  has_many(:completions, class_name: "Completion", foreign_key: "chore_id", dependent: :destroy)

  # How many days ahead counts as "due soon", for the home page and reminder emails.
  DUE_SOON_DAYS = 2

  def scheduled?
    return self.schedule_type == "scheduled"
  end

  def flagged?
    return self.flagged_at.present?
  end

  # One word for how urgent this chore is. The home page groups chores by it.
  def status
    if self.flagged?
      return "flagged"
    elsif !self.scheduled?
      return "as_needed"
    elsif self.next_due_on.blank?
      return "later"
    elsif self.next_due_on < Date.current
      return "overdue"
    elsif self.next_due_on == Date.current
      return "today"
    elsif self.next_due_on <= Date.current + DUE_SOON_DAYS
      return "soon"
    else
      return "later"
    end
  end

  # "Once a day", "Twice a week", "3 times a month", or "When needed".
  def frequency_in_words
    if !self.scheduled?
      return "When needed"
    end

    times = { 1 => "Once", 2 => "Twice" }.fetch(self.times_per_period, "#{self.times_per_period} times")
    return "#{times} a #{self.period}"
  end

  # Days between one time and the next: "twice a week" is every 4 days (7 / 2, rounded),
  # "3 times a month" every 10. Never less than 1 day.
  def days_between
    days_in_period = { "day" => 1, "week" => 7, "month" => 30 }.fetch(self.period, 7)
    times = [self.times_per_period.to_i, 1].max

    return [(days_in_period.to_f / times).round, 1].max
  end

  # The roommate whose turn comes after the current one, in the order they joined,
  # skipping anyone who's away on the day the chore is next due.
  def next_assignee(due_on)
    roommates = self.household.users.order({ :id => :asc }).to_a

    if roommates.empty?
      return nil
    end

    current_position = roommates.index(self.current_assignee) || -1

    # Go round the list once, starting with the person after the current one.
    1.upto(roommates.length) do |offset|
      candidate = roommates.at((current_position + offset) % roommates.length)

      if !candidate.away_on?(due_on)
        return candidate
      end
    end

    # Everyone is away: just take the next person.
    return roommates.at((current_position + 1) % roommates.length)
  end

  # Record that `user` did this chore, then get it ready for next time:
  # clear the checklist and the flag, set the next due date, and pass the turn on.
  def mark_done(user)
    completion = Completion.new
    completion.chore_id = self.id
    completion.user_id = user.id
    completion.completed_at = Time.current
    completion.save

    self.chore_steps.update_all({ :checked => false })

    self.flagged_at = nil
    self.flagged_by_id = nil

    if self.scheduled?
      self.next_due_on = Date.current + self.days_between
    end

    # The reminder emails start over for the new due date.
    self.due_soon_reminded_at = nil
    self.overdue_reminded_at = nil

    next_person = self.next_assignee(self.next_due_on || Date.current)
    self.current_assignee_id = next_person&.id

    self.save

    return completion
  end
end
