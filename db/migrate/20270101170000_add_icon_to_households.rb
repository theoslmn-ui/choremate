class AddIconToHouseholds < ActiveRecord::Migration[8.0]
  def change
    # An emoji from Household::ICONS. Blank means the usual house.
    add_column(:households, :icon, :string)
  end
end
