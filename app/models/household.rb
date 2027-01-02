# == Schema Information
#
# Table name: households
#
#  id          :bigint           not null, primary key
#  icon        :string
#  invite_code :string
#  name        :string
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#  leader_id   :integer
#
class Household < ApplicationRecord
  # The icons a leader can pick, with what each one shows. The first is the usual one.
  ICONS = {
    "🏠" => "House", "🏡" => "House with a garden", "🏢" => "Apartment building", "🏘️" => "Houses", "🏰" => "Castle", "⛺" => "Tent",
    "🛋️" => "Couch", "🔑" => "Key", "🧹" => "Broom", "🍕" => "Pizza", "☕" => "Coffee", "🌻" => "Sunflower",
    "🌵" => "Cactus", "🌈" => "Rainbow", "⭐" => "Star", "🔥" => "Fire", "🎮" => "Game controller", "🎸" => "Guitar",
    "📚" => "Books", "🚀" => "Rocket", "🐶" => "Dog", "🐱" => "Cat", "🦊" => "Fox", "🦄" => "Unicorn"
  }.freeze

  validates(:name, presence: true)
  validates(:icon, inclusion: { in: ICONS.keys }, allow_nil: true)
  validates(:invite_code, presence: true, uniqueness: true)

  has_many(:users, class_name: "User", foreign_key: "household_id", dependent: :nullify)
  has_many(:chores, class_name: "Chore", foreign_key: "household_id", dependent: :destroy)

  has_many(:completions, through: :chores)

  # The roommate in charge: only they can accept, remove, or make someone else leader.
  belongs_to(:leader, class_name: "User", foreign_key: "leader_id", optional: true)

  # People who entered the invite code and are waiting for the leader to accept them.
  has_many(:join_requests, class_name: "User", foreign_key: "requested_household_id", dependent: :nullify)

  # Every new household gets a short code that roommates type in to join.
  before_validation(:set_invite_code, { :on => :create })

  # The icon to show: the one that was picked, or the usual house.
  def picture
    return self.icon.presence || ICONS.keys.first
  end

  # Take `user` out of this household. Any chores that were their turn pass to
  # someone who's still here, and if they were the leader, the roommate who joined
  # earliest becomes leader. Dummies can't lead, and go when the last real person does.
  def remove_member(user)
    user.household_id = nil
    user.save

    self.chores.where({ :current_assignee_id => user.id }).each do |a_chore|
      a_chore.current_assignee = a_chore.next_assignee(a_chore.next_due_on || Date.current)
      a_chore.save
    end

    if self.leader_id == user.id
      self.leader_id = self.users.where({ :dummy => false }).order({ :id => :asc }).first&.id
      self.save
    end

    if !user.dummy? && self.users.where({ :dummy => false }).none?
      self.users.where({ :dummy => true }).each do |a_dummy|
        a_dummy.update_columns({ :household_id => nil })
        a_dummy.destroy
      end
    end
  end

  # Which chores fall on each day from today to `last_day`, e.g. { a_date => [chore, chore] }.
  def chores_by_day(last_day)
    days = Hash.new { |hash, day| hash[day] = [] }

    self.chores.includes(:current_assignee).order({ :name => :asc }).each do |a_chore|
      a_chore.due_dates(last_day).each { |a_date| days[a_date].push(a_chore) }
    end

    return days
  end

  # How many days in a row someone did a chore. Today only counts once something's done,
  # so the streak isn't lost until the day is over.
  def day_streak
    days = self.completions.pluck(:completed_at).map(&:to_date).to_set
    a_day = Date.current

    if !days.include?(a_day)
      a_day = a_day - 1
    end

    streak = 0

    while days.include?(a_day)
      streak = streak + 1
      a_day = a_day - 1
    end

    return streak
  end

  # How many turns in a row each roommate has done on time, e.g. { user_id => 3 }.
  # A late turn starts them over. Only their own turns count: if someone else covers one on
  # time, their streak stays as it was, and helping with a late one doesn't hurt the helper.
  def on_time_streaks
    past_turns = self.completions.where.not({ :due_on => nil }).order({ :completed_at => :desc, :id => :desc }).group_by(&:turn_user_id)
    late_now = self.chores.select { |a_chore| a_chore.due_on.present? && a_chore.due_on < Date.current }
    late_user_ids = late_now.map(&:current_assignee_id)

    streaks = {}

    self.users.each do |a_roommate|
      if late_user_ids.include?(a_roommate.id)
        streaks[a_roommate.id] = 0
      else
        turns_since_late = past_turns.fetch(a_roommate.id, []).take_while(&:on_time?)
        streaks[a_roommate.id] = turns_since_late.count { |a_turn| a_turn.user_id == a_roommate.id }
      end
    end

    return streaks
  end

  private

  def set_invite_code
    if self.invite_code.blank?
      # 6 letters and numbers, leaving out ones that are easy to mix up (0/O, 1/I).
      letters = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789".chars
      self.invite_code = Array.new(6) { letters.sample }.join

      while Household.exists?({ :invite_code => self.invite_code })
        self.invite_code = Array.new(6) { letters.sample }.join
      end
    end
  end
end
