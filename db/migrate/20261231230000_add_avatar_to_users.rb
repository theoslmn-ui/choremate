class AddAvatarToUsers < ActiveRecord::Migration[8.0]
  def change
    # The emoji someone picked for their circle. Blank = the first letter of their name.
    add_column(:users, :avatar, :string)
  end
end
