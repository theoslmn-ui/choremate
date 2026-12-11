# == Schema Information
#
# Table name: chore_steps
#
#  id         :bigint           not null, primary key
#  checked    :boolean
#  position   :integer
#  title      :string
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  chore_id   :integer
#
class ChoreStep < ApplicationRecord
  validates(:title, presence: true)

  belongs_to(:chore, class_name: "Chore", foreign_key: "chore_id")
end
