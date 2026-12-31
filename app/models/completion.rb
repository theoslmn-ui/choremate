# == Schema Information
#
# Table name: completions
#
#  id           :bigint           not null, primary key
#  completed_at :datetime
#  due_on       :date
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#  chore_id     :integer
#  turn_user_id :integer
#  user_id      :integer
#
class Completion < ApplicationRecord
  validates(:completed_at, presence: true)

  belongs_to(:chore, class_name: "Chore", foreign_key: "chore_id")
  belongs_to(:user, class_name: "User", foreign_key: "user_id", optional: true)

  # Whose turn it was, which isn't always who did it.
  belongs_to(:turn_user, class_name: "User", foreign_key: "turn_user_id", optional: true)

  def on_time?
    return self.due_on.present? && self.completed_at.to_date <= self.due_on
  end
end
