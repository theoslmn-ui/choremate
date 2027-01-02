class AddIconToChores < ActiveRecord::Migration[8.0]
  def change
    # The emoji someone picked for the chore. Blank = guess one from its name.
    add_column(:chores, :icon, :string)
  end
end
