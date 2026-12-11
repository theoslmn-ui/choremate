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
end
