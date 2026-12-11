# == Schema Information
#
# Table name: completions
#
#  id           :bigint           not null, primary key
#  completed_at :datetime
#  created_at   :datetime         not null
#  updated_at   :datetime         not null
#  chore_id     :integer
#  user_id      :integer
#
class Completion < ApplicationRecord
  validates(:completed_at, presence: true)

  belongs_to(:chore, class_name: "Chore", foreign_key: "chore_id")
  belongs_to(:user, class_name: "User", foreign_key: "user_id", optional: true)
end
