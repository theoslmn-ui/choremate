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
end
