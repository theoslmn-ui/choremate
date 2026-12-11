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
end
