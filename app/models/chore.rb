# == Schema Information
#
# Table name: chores
#
#  id                        :bigint           not null, primary key
#  description               :text
#  due_soon_reminded_at      :datetime
#  flagged_at                :datetime
#  icon                      :string
#  name                      :string
#  next_due_on               :date
#  overdue_remind_every_days :integer          default(1)
#  overdue_reminded_at       :datetime
#  period                    :string
#  remind_days_before        :integer          default(1)
#  needed_at                 :datetime
#  repeat_every              :integer
#  schedule_type             :string
#  weekdays                  :integer          default([]), not null, is an Array
#  created_at                :datetime         not null
#  updated_at                :datetime         not null
#  current_assignee_id       :integer
#  flagged_by_id             :integer
#  household_id              :integer
#  needed_by_id              :integer
#
class Chore < ApplicationRecord
  # The icons people can pick, with what each one shows.
  ICONS = {
    "🧹" => "Broom", "🗑️" => "Trash can", "♻️" => "Recycling", "🍽️" => "Plate", "🍳" => "Frying pan", "🧊" => "Ice",
    "🛁" => "Bath", "🚽" => "Toilet", "🧼" => "Soap", "🧽" => "Sponge", "🧴" => "Bottle", "🧻" => "Paper roll",
    "🧺" => "Laundry basket", "👕" => "Shirt", "🛏️" => "Bed", "🛋️" => "Couch", "🪟" => "Window", "🚪" => "Door",
    "🪴" => "Plant", "🌳" => "Tree", "🐾" => "Paw prints", "🐶" => "Dog", "🐱" => "Cat", "🛒" => "Shopping cart", "📦" => "Box", "📬" => "Mailbox",
    "💵" => "Money", "💡" => "Light bulb", "🔧" => "Wrench", "🔋" => "Battery", "🚗" => "Car", "✨" => "Sparkles"
  }.freeze

  validates(:name, presence: true)
  validates(:icon, inclusion: { in: ICONS.keys }, allow_nil: true)
  validates(:schedule_type, inclusion: { in: ["scheduled", "as_needed"] })
  validates(:period, inclusion: { in: ["day", "week", "month", "year"] }, allow_blank: true)
  validates(:repeat_every, numericality: { only_integer: true, greater_than: 0 }, allow_blank: true)
  validates(:remind_days_before, inclusion: { in: [0, 1, 2, 7] }, allow_blank: true)
  validates(:overdue_remind_every_days, inclusion: { in: [1, 2, 7] }, allow_blank: true)

  # A repeating chore needs to know how often, and when it's first due.
  validates(:period, presence: true, if: :scheduled?)
  validates(:repeat_every, presence: true, if: :scheduled?)
  validates(:next_due_on, presence: true, if: :scheduled?)

  belongs_to(:household, class_name: "Household", foreign_key: "household_id")
  belongs_to(:current_assignee, class_name: "User", foreign_key: "current_assignee_id", optional: true)
  belongs_to(:flagged_by, class_name: "User", foreign_key: "flagged_by_id", optional: true)
  belongs_to(:needed_by, class_name: "User", foreign_key: "needed_by_id", optional: true)
  has_many(:chore_steps, class_name: "ChoreStep", foreign_key: "chore_id", dependent: :destroy)
  has_many(:completions, class_name: "Completion", foreign_key: "chore_id", dependent: :destroy)

  # How many days ahead counts as "due soon", for the home page and reminder emails.
  DUE_SOON_DAYS = 2

  def scheduled?
    return self.schedule_type == "scheduled"
  end

  # Anyone can flag a chore that's urgent, so it goes to the top of the list.
  def flagged?
    return self.flagged_at.present?
  end

  # Has someone said this "when needed" chore needs doing?
  def needed?
    return !self.scheduled? && self.needed_at.present?
  end

  # The day this chore is due. A "when needed" chore has no date until someone says it
  # needs doing, and then it's due that same day.
  def due_on
    if self.scheduled?
      return self.next_due_on
    else
      return self.needed_at&.to_date
    end
  end

  # One word for how urgent this chore is. The home page groups chores by it.
  def status
    if self.flagged?
      return "flagged"
    elsif !self.scheduled? && self.due_on.blank?
      return "as_needed"
    elsif self.due_on.blank?
      return "later"
    elsif self.due_on < Date.current
      return "overdue"
    elsif self.due_on == Date.current
      return "today"
    elsif self.due_on <= Date.current + DUE_SOON_DAYS
      return "soon"
    else
      return "later"
    end
  end

  # The choices the chore form offers, as [label, value] pairs for a dropdown.
  REPEAT_CHOICES = [["Daily", "day"], ["Weekly", "week"], ["Monthly", "month"], ["Yearly", "year"], ["When needed", "as_needed"]]

  # Chores to start a new one from: name, icon, how it usually repeats, and every how many.
  LIBRARY = {
    "Kitchen" => [
      ["Wash the dishes", "🍽️", "day", 1], ["Empty the dishwasher", "🍽️", "day", 1], ["Wipe the counters", "🧽", "day", 1],
      ["Clean the stove", "🍳", "week", 1], ["Clean the microwave", "🧽", "week", 2], ["Clean the fridge", "🧊", "month", 1], ["Clean the oven", "🍳", "month", 3]
    ],
    "Bathroom" => [
      ["Clean the bathroom", "🛁", "week", 1], ["Clean the toilet", "🚽", "week", 1], ["Clean the shower", "🛁", "week", 1],
      ["Mop the bathroom floor", "🧼", "week", 1], ["Change the towels", "🧺", "week", 1]
    ],
    "Living areas" => [
      ["Vacuum", "🧹", "week", 1], ["Mop the floors", "🧹", "week", 1], ["Dust", "🧹", "week", 2],
      ["Tidy the living room", "🛋️", "week", 1], ["Clean the windows", "🪟", "month", 3]
    ],
    "Laundry" => [["Do the laundry", "🧺", "week", 1], ["Wash the kitchen towels", "🧺", "week", 1], ["Change the sheets", "🛏️", "week", 2]],
    "Trash" => [["Take out the trash", "🗑️", "week", 1], ["Take out the recycling", "♻️", "week", 1], ["Empty the small bins", "🗑️", "week", 1]],
    "Shopping and bills" => [
      ["Buy groceries", "🛒", "week", 1], ["Restock paper towels", "🧻", "as_needed", 1], ["Restock toilet paper", "🧻", "as_needed", 1],
      ["Restock cleaning supplies", "🧴", "as_needed", 1], ["Pay the rent", "💵", "month", 1], ["Pay the bills", "💵", "month", 1]
    ],
    "Pets" => [["Feed the dog", "🐶", "day", 1], ["Walk the dog", "🐶", "day", 1], ["Feed the cat", "🐱", "day", 1], ["Clean the litter box", "🐱", "day", 1]],
    "Home and garden" => [
      ["Water the plants", "🪴", "week", 1], ["Mow the lawn", "🌳", "week", 2], ["Get the mail", "📬", "day", 1], ["Wash the car", "🚗", "month", 1],
      ["Change the air filter", "🔧", "month", 3], ["Test the smoke alarm", "🔋", "month", 1], ["Replace light bulbs", "💡", "as_needed", 1]
    ]
  }.freeze

  # The few shown on the add page itself, without opening the library.
  SUGGESTIONS = ["Wash the dishes", "Take out the trash", "Clean the bathroom", "Vacuum"].freeze

  REMIND_BEFORE_CHOICES = [["On the day it's due", 0], ["1 day before", 1], ["2 days before", 2], ["1 week before", 7], ["Don't remind", nil]]
  OVERDUE_REMIND_CHOICES = [["Every day until it's done", 1], ["Every 2 days", 2], ["Once a week", 7], ["Don't remind", nil]]

  # Does this chore fall on chosen days of the week?
  def on_weekdays?
    return self.scheduled? && self.period == "week" && self.weekdays.any?
  end

  # `date`, or the first chosen weekday after it.
  def first_weekday_from(date)
    if !self.on_weekdays? || date.nil?
      return date
    end

    return (date..(date + 6)).find { |a_date| self.weekdays.include?(a_date.wday) }
  end

  # The chosen days were changed, so move the next due date onto one of them. It stays in the
  # week it was in, so "every 2 weeks" keeps its rhythm. A late chore stays late until it's done.
  def move_to_weekdays
    if !self.on_weekdays? || self.next_due_on.nil? || self.next_due_on < Date.current
      return
    end

    self.next_due_on = self.first_weekday_from([self.next_due_on.beginning_of_week(:sunday), Date.current].max)
    self.due_soon_reminded_at = nil
  end

  # "Every day", "Every 2 weeks", "Every Tuesday and Friday", "Every year", or "When needed".
  def frequency_in_words
    if !self.scheduled?
      return "When needed"
    end

    if self.on_weekdays?
      # Short names when there are a lot of them: "Every Mon, Wed, and Fri".
      names = self.weekdays.length > 2 ? Date::ABBR_DAYNAMES : Date::DAYNAMES
      days = self.weekdays.sort.map { |a_day| names.at(a_day) }.to_sentence

      if self.repeat_every.to_i > 1
        return "Every #{self.repeat_every} weeks on #{days}"
      elsif self.weekdays.length == 7
        return "Every day"
      else
        return "Every #{days}"
      end
    end

    if self.repeat_every.to_i <= 1
      return "Every #{self.period}"
    else
      return "Every #{self.repeat_every} #{self.period.pluralize}"
    end
  end

  # The date one repeat after `date`: a day, 2 weeks, a month, a year...
  # Months and years follow the calendar, so the 31st becomes the last day of a short month.
  # With chosen weekdays, it's the next of those days, which can be in the same week.
  def one_repeat_after(date)
    amount = [self.repeat_every.to_i, 1].max

    if self.on_weekdays?
      later_this_week = self.weekdays.sort.find { |a_day| a_day > date.wday }

      if later_this_week.present?
        return date + (later_this_week - date.wday)
      else
        return date.beginning_of_week(:sunday) + amount.weeks + self.weekdays.min
      end
    end

    if self.period == "day"
      return date + amount.days
    elsif self.period == "week"
      return date + amount.weeks
    elsif self.period == "month"
      return date + amount.months
    else
      return date + amount.years
    end
  end

  # The next due date after the chore is done. Like a calendar repeat, it steps on from
  # the old due date (so "every Monday" stays on Mondays), skipping any dates already past.
  def next_due_date
    next_date = self.one_repeat_after(self.next_due_on || Date.current)

    while next_date <= Date.current
      next_date = self.one_repeat_after(next_date)
    end

    return next_date
  end

  # Every date this chore falls on from today to `last_day`, repeats included.
  # A late chore counts as due today.
  def due_dates(last_day)
    if self.due_on.blank?
      return []
    elsif !self.scheduled?
      return [Date.current] # it doesn't repeat
    end

    dates = [[self.next_due_on, Date.current].max]
    a_date = self.next_due_date

    while a_date <= last_day
      dates.push(a_date)
      a_date = self.one_repeat_after(a_date)
    end

    return dates.select { |date| date <= last_day }
  end

  # Reminders, by email and phone notification. The send_reminders rake task asks these each time it runs.

  # Remind whoever's turn it is about chores that are coming up or overdue.
  # Used by `rake send_reminders` and by the daily /send_reminders URL.
  # Returns one line per reminder sent, like "Overdue: Clean the bathroom -> Dave".
  def self.send_reminders
    sent = []

    Chore.includes(:current_assignee).find_each do |a_chore|
      # Nobody to remind, a dummy, or they're away (the rotation will have passed it on).
      if a_chore.current_assignee.nil? || a_chore.current_assignee.dummy? || a_chore.current_assignee.away_now?
        next
      end

      # One reminder that goes wrong shouldn't stop everyone else's, so a failure is noted
      # and skipped. A chore whose reminder didn't get through by email or phone isn't
      # marked as reminded, so it's tried again the next day.
      begin
        if a_chore.overdue_reminder_needed?
          if !a_chore.remind_assignee(ChoreMailer.overdue(a_chore), "This is overdue, and it's your turn.")
            next
          end

          a_chore.overdue_reminded_at = Time.current
          a_chore.save
          sent.push("Overdue: #{a_chore.name} -> #{a_chore.current_assignee.name}")
        elsif a_chore.due_soon_reminder_needed?
          if !a_chore.remind_assignee(ChoreMailer.due_soon(a_chore), "It's your turn. Due #{a_chore.next_due_on.strftime("%A, %B %-d")}.")
            next
          end

          a_chore.due_soon_reminded_at = Time.current
          a_chore.save
          sent.push("Due soon: #{a_chore.name} -> #{a_chore.current_assignee.name}")
        end
      rescue StandardError => error
        Rails.logger.error("Reminder for chore #{a_chore.id} failed: #{error.message}")
      end
    end

    return sent
  end

  # Send one reminder both ways. They're separate, so a phone still gets its notification
  # when the email can't be delivered (say, to an address the mail service refuses).
  # Returns true if at least one of them got through.
  def remind_assignee(email, phone_message)
    notified = self.current_assignee.notify_phones(self.name, phone_message, "/chores/#{self.id}")

    begin
      email.deliver_now
      emailed = true
    rescue StandardError => error
      Rails.logger.error("Reminder email for chore #{self.id} failed: #{error.message}")
      emailed = false
    end

    return emailed || notified
  end

  # Time for the "coming up" email? That's from `remind_days_before` days before the due
  # date until the due date itself, once per due date.
  def due_soon_reminder_needed?
    if !self.scheduled? || self.next_due_on.blank? || self.remind_days_before.nil?
      return false
    end

    if self.current_assignee.nil? || self.due_soon_reminded_at.present?
      return false
    end

    first_reminder_day = self.next_due_on - self.remind_days_before

    return Date.current >= first_reminder_day && Date.current <= self.next_due_on
  end

  # Time for an "overdue" email? Every `overdue_remind_every_days` days while it's overdue.
  def overdue_reminder_needed?
    if self.due_on.blank? || self.due_on >= Date.current || self.overdue_remind_every_days.nil? || self.current_assignee.nil?
      return false
    end

    if self.overdue_reminded_at.nil?
      return true
    end

    return self.overdue_reminded_at.to_date <= Date.current - self.overdue_remind_every_days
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
    completion.turn_user_id = self.current_assignee_id

    completion.due_on = self.due_on

    completion.save

    self.chore_steps.update_all({ :checked => false })

    self.flagged_at = nil
    self.flagged_by_id = nil
    self.needed_at = nil
    self.needed_by_id = nil

    if self.scheduled?
      self.next_due_on = self.next_due_date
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
