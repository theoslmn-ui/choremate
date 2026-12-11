# == Schema Information
#
# Table name: households
#
#  id          :bigint           not null, primary key
#  invite_code :string
#  name        :string
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#
class Household < ApplicationRecord
  validates(:name, presence: true)
  validates(:invite_code, presence: true, uniqueness: true)

  has_many(:users, class_name: "User", foreign_key: "household_id", dependent: :nullify)
  has_many(:chores, class_name: "Chore", foreign_key: "household_id", dependent: :destroy)

  # Every new household gets a short code that roommates type in to join.
  before_validation(:set_invite_code, { :on => :create })

  # Take `user` out of this household. Any chores that were their turn pass to
  # someone who's still here.
  def remove_member(user)
    user.household_id = nil
    user.save

    self.chores.where({ :current_assignee_id => user.id }).each do |a_chore|
      a_chore.current_assignee = a_chore.next_assignee(a_chore.next_due_on || Date.current)
      a_chore.save
    end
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
