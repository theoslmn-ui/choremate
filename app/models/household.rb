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
end
