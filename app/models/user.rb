# == Schema Information
#
# Table name: users
#
#  id                     :bigint           not null, primary key
#  avatar                 :string
#  away_from              :date
#  away_until             :date
#  dummy                  :boolean          default(FALSE), not null
#  email                  :string           default(""), not null
#  encrypted_password     :string           default(""), not null
#  google_uid             :string
#  name                   :string
#  password_set           :boolean          default(TRUE), not null
#  remember_created_at    :datetime
#  reset_password_sent_at :datetime
#  reset_password_token   :string
#  created_at             :datetime         not null
#  updated_at             :datetime         not null
#  household_id           :integer
#  requested_household_id :integer
#
# Indexes
#
#  index_users_on_email                 (email) UNIQUE
#  index_users_on_google_uid            (google_uid) UNIQUE
#  index_users_on_reset_password_token  (reset_password_token) UNIQUE
#
class User < ApplicationRecord
  # The avatars people can pick, with what each one shows.
  AVATARS = {
    "🦊" => "Fox", "🐻" => "Bear", "🐼" => "Panda", "🐨" => "Koala", "🐯" => "Tiger",
    "🦁" => "Lion", "🐸" => "Frog", "🐙" => "Octopus", "🦉" => "Owl", "🐧" => "Penguin",
    "🐢" => "Turtle", "🦄" => "Unicorn", "🐝" => "Bee", "🦋" => "Butterfly", "🐳" => "Whale"
  }.freeze

  # How many generated dummy roommates a household can have.
  MOST_DUMMIES = 5

  # Include default devise modules. Others available are:
  # :confirmable, :lockable, :timeoutable, :trackable and :omniauthable
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable,
         :omniauthable, omniauth_providers: [:google_oauth2]

  validates(:name, presence: true)
  # nil = hasn't picked yet, "" = picked their first letter.
  validates(:avatar, inclusion: { in: AVATARS.keys }, allow_blank: true)
  validate(:away_dates_make_sense)

  belongs_to(:household, class_name: "Household", foreign_key: "household_id", optional: true)
  has_many(:assigned_chores, class_name: "Chore", foreign_key: "current_assignee_id", dependent: :nullify)
  has_many(:flagged_chores, class_name: "Chore", foreign_key: "flagged_by_id", dependent: :nullify)
  has_many(:needed_chores, class_name: "Chore", foreign_key: "needed_by_id", dependent: :nullify)
  has_many(:completions, class_name: "Completion", foreign_key: "user_id", dependent: :nullify)
  has_many(:past_turns, class_name: "Completion", foreign_key: "turn_user_id", dependent: :nullify)

  # The phones I've turned notifications on for.
  has_many(:push_subscriptions, class_name: "PushSubscription", foreign_key: "user_id", dependent: :destroy)

  # Signed up with Google and later picked a password? Remember that they have one now.
  before_update(:note_password_was_set, if: :will_save_change_to_encrypted_password?)

  # A household I've asked to join, waiting for its leader to accept me.
  belongs_to(:requested_household, class_name: "Household", foreign_key: "requested_household_id", optional: true)

  # Households I lead. If I delete my account, they need a new leader (see below).
  has_many(:led_households, class_name: "Household", foreign_key: "leader_id")

  # Deleting my account works like leaving my household first: my chores and the
  # leader role pass to the rest of my roommates. "prepend" runs it before the
  # "dependent" lines above, which would leave my chores as nobody's turn.
  before_destroy(:leave_household_first, prepend: true)

  # Show a notification on all my phones. Returns true if it went out to at least one.
  def notify_phones(title, body, path)
    if !PushSubscription.available?
      return false
    end

    results = self.push_subscriptions.map { |a_phone| a_phone.deliver(title, body, path) }

    return results.any?
  end

  # Is "Continue with Google" set up? (See config/initializers/devise.rb.)
  def self.google_sign_in_available?
    return Devise.omniauth_configs.key?(:google_oauth2)
  end

  # A new account for someone who pressed "Continue with Google". Devise wants everyone to
  # have a password, so they get a long random one that nobody knows.
  def self.create_from_google(google)
    the_user = User.new
    the_user.google_uid = google.uid
    the_user.email = google.info.email
    the_user.name = google.info.name.presence || google.info.email.split("@").first
    the_user.password = Devise.friendly_token(40)
    the_user.password_set = false
    the_user.save

    return the_user
  end

  # A made-up roommate, to try things out with, called "Dummy 1", "Dummy 2"... The email address can't exist (".invalid" is
  # reserved for that) and nobody knows the password.
  def self.create_dummy(household)
    names = (1..MOST_DUMMIES).map { |number| "Dummy #{number}" }
    names_left = names - household.users.pluck(:name)

    the_user = User.new
    the_user.dummy = true
    the_user.name = names_left.first || "Dummy"
    the_user.avatar = AVATARS.keys.sample
    the_user.email = "dummy-#{SecureRandom.hex(12)}@choremate.invalid"
    the_user.password = Devise.friendly_token(40)
    the_user.household_id = household.id
    the_user.save

    return the_user
  end

  # Devise asks this whenever someone signs in. Dummies never can.
  def active_for_authentication?
    return super && !self.dummy?
  end

  # True if the user has said they're away on this date.
  def away_on?(date)
    if self.away_from.blank? || self.away_until.blank?
      return false
    end

    return date >= self.away_from && date <= self.away_until
  end

  def away_now?
    return self.away_on?(Date.current)
  end

  # Pass on any of my chores that would come due while I'm away, to the next roommate
  # who's around. Returns the chores that were handed off.
  def hand_off_chores_while_away
    handed_off = []

    self.assigned_chores.each do |a_chore|
      due_on = a_chore.next_due_on || Date.current

      if self.away_on?(due_on)
        next_person = a_chore.next_assignee(due_on)

        if next_person.present? && next_person.id != self.id
          a_chore.current_assignee_id = next_person.id
          a_chore.save
          handed_off.push(a_chore)
        end
      end
    end

    return handed_off
  end

  private

  def note_password_was_set
    self.password_set = true
  end

  def leave_household_first
    if self.household.present?
      self.household.remove_member(self)
    end
  end

  def away_dates_make_sense
    if self.away_from.present? != self.away_until.present?
      errors.add(:base, "Pick both the day you leave and the day you're back")
    elsif self.away_from.present? && self.away_until < self.away_from
      errors.add(:away_until, "can't be before the day you leave")
    end
  end
end
