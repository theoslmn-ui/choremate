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
end
