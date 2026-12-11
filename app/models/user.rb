# == Schema Information
#
# Table name: users
#
#  id                     :bigint           not null, primary key
#  away_from              :date
#  away_until             :date
#  email                  :string           default(""), not null
#  encrypted_password     :string           default(""), not null
#  name                   :string
#  remember_created_at    :datetime
#  reset_password_sent_at :datetime
#  reset_password_token   :string
#  created_at             :datetime         not null
#  updated_at             :datetime         not null
#  household_id           :integer
#
# Indexes
#
#  index_users_on_email                 (email) UNIQUE
#  index_users_on_reset_password_token  (reset_password_token) UNIQUE
#
class User < ApplicationRecord
  # Include default devise modules. Others available are:
  # :confirmable, :lockable, :timeoutable, :trackable and :omniauthable
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable

  validates(:name, presence: true)

  belongs_to(:household, class_name: "Household", foreign_key: "household_id", optional: true)
  has_many(:assigned_chores, class_name: "Chore", foreign_key: "current_assignee_id", dependent: :nullify)
  has_many(:flagged_chores, class_name: "Chore", foreign_key: "flagged_by_id", dependent: :nullify)
  has_many(:completions, class_name: "Completion", foreign_key: "user_id", dependent: :nullify)

  # True if the user has said they're away on this date.
  def away_on?(date)
    if self.away_from.blank? || self.away_until.blank?
      return false
    end

    return date >= self.away_from && date <= self.away_until
  end
end
